;; title: NarrativeProtocol
;; version: 1.0.0
;; summary: Participatory narrative governance contract for community-driven storytelling
;; description: Enables community coordination through story token mechanics and escrow-based content release

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-insufficient-tokens (err u104))
(define-constant err-invalid-amount (err u105))
(define-constant err-content-locked (err u106))
(define-constant err-voting-ended (err u107))
(define-constant err-voting-active (err u108))
(define-constant err-already-voted (err u109))

;; Data Variables
(define-data-var story-count uint u0)
(define-data-var plot-count uint u0)
(define-data-var character-count uint u0)
(define-data-var content-count uint u0)

;; Data Maps

;; Story Token Balances
(define-map story-tokens
    principal
    uint
)

;; Story Chapters/Arcs
(define-map stories
    uint
    {
        creator: principal,
        title: (string-ascii 100),
        description: (string-ascii 500),
        active: bool,
        total-tokens-staked: uint,
        created-at: uint
    }
)

;; Plot Proposals
(define-map plot-proposals
    uint
    {
        story-id: uint,
        proposer: principal,
        description: (string-ascii 500),
        votes-for: uint,
        votes-against: uint,
        voting-ends: uint,
        executed: bool,
        approved: bool
    }
)

;; Character Determinations
(define-map characters
    uint
    {
        story-id: uint,
        creator: principal,
        name: (string-ascii 50),
        description: (string-ascii 300),
        active: bool,
        token-weight: uint
    }
)

;; Content in Escrow
(define-map escrowed-content
    uint
    {
        story-id: uint,
        creator: principal,
        content-hash: (string-ascii 64),
        unlock-tokens-required: uint,
        current-tokens: uint,
        released: bool,
        created-at: uint
    }
)

;; User Stakes in Stories
(define-map user-story-stakes
    {user: principal, story-id: uint}
    uint
)

;; Vote Records
(define-map plot-votes
    {user: principal, plot-id: uint}
    bool
)

;; Token Delegations
(define-map token-delegations
    {delegator: principal, story-id: uint}
    principal
)

;; Public Functions

;; Mint story tokens to a user (owner only for initial distribution)
(define-public (mint-tokens (recipient principal) (amount uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (> amount u0) err-invalid-amount)
        (ok (map-set story-tokens recipient (+ (get-token-balance recipient) amount)))
    )
)

;; Create a new story/narrative arc
(define-public (create-story (title (string-ascii 100)) (description (string-ascii 500)))
    (let
        (
            (new-story-id (+ (var-get story-count) u1))
        )
        (map-set stories new-story-id {
            creator: tx-sender,
            title: title,
            description: description,
            active: true,
            total-tokens-staked: u0,
            created-at: stacks-block-height
        })
        (var-set story-count new-story-id)
        (ok new-story-id)
    )
)

;; Stake tokens in a story for voting power
(define-public (stake-in-story (story-id uint) (amount uint))
    (let
        (
            (user-balance (get-token-balance tx-sender))
            (current-stake (default-to u0 (map-get? user-story-stakes {user: tx-sender, story-id: story-id})))
            (story (unwrap! (map-get? stories story-id) err-not-found))
        )
        (asserts! (>= user-balance amount) err-insufficient-tokens)
        (asserts! (> amount u0) err-invalid-amount)
        (asserts! (get active story) err-not-found)

        ;; Update user balance
        (map-set story-tokens tx-sender (- user-balance amount))

        ;; Update stake
        (map-set user-story-stakes
            {user: tx-sender, story-id: story-id}
            (+ current-stake amount)
        )

        ;; Update story total
        (map-set stories story-id
            (merge story {total-tokens-staked: (+ (get total-tokens-staked story) amount)})
        )

        (ok true)
    )
)

;; Unstake tokens from a story
(define-public (unstake-from-story (story-id uint) (amount uint))
    (let
        (
            (current-stake (unwrap! (map-get? user-story-stakes {user: tx-sender, story-id: story-id}) err-not-found))
            (story (unwrap! (map-get? stories story-id) err-not-found))
        )
        (asserts! (>= current-stake amount) err-insufficient-tokens)
        (asserts! (> amount u0) err-invalid-amount)

        ;; Update stake
        (map-set user-story-stakes
            {user: tx-sender, story-id: story-id}
            (- current-stake amount)
        )

        ;; Return tokens to user
        (map-set story-tokens tx-sender (+ (get-token-balance tx-sender) amount))

        ;; Update story total
        (map-set stories story-id
            (merge story {total-tokens-staked: (- (get total-tokens-staked story) amount)})
        )

        (ok true)
    )
)

;; Propose a plot development
(define-public (propose-plot (story-id uint) (description (string-ascii 500)) (voting-duration uint))
    (let
        (
            (new-plot-id (+ (var-get plot-count) u1))
            (story (unwrap! (map-get? stories story-id) err-not-found))
            (user-stake (default-to u0 (map-get? user-story-stakes {user: tx-sender, story-id: story-id})))
        )
        (asserts! (get active story) err-not-found)
        (asserts! (> user-stake u0) err-unauthorized)

        (map-set plot-proposals new-plot-id {
            story-id: story-id,
            proposer: tx-sender,
            description: description,
            votes-for: u0,
            votes-against: u0,
            voting-ends: (+ stacks-block-height voting-duration),
            executed: false,
            approved: false
        })

        (var-set plot-count new-plot-id)
        (ok new-plot-id)
    )
)

;; Vote on a plot proposal
(define-public (vote-on-plot (plot-id uint) (vote-for bool))
    (let
        (
            (proposal (unwrap! (map-get? plot-proposals plot-id) err-not-found))
            (user-stake (default-to u0 (map-get? user-story-stakes {user: tx-sender, story-id: (get story-id proposal)})))
            (already-voted (default-to false (map-get? plot-votes {user: tx-sender, plot-id: plot-id})))
        )
        (asserts! (> user-stake u0) err-insufficient-tokens)
        (asserts! (not already-voted) err-already-voted)
        (asserts! (< stacks-block-height (get voting-ends proposal)) err-voting-ended)

        ;; Record vote
        (map-set plot-votes {user: tx-sender, plot-id: plot-id} true)

        ;; Update vote counts weighted by stake
        (if vote-for
            (map-set plot-proposals plot-id
                (merge proposal {votes-for: (+ (get votes-for proposal) user-stake)})
            )
            (map-set plot-proposals plot-id
                (merge proposal {votes-against: (+ (get votes-against proposal) user-stake)})
            )
        )

        (ok true)
    )
)

;; Execute a plot proposal if voting passed
(define-public (execute-plot-proposal (plot-id uint))
    (let
        (
            (proposal (unwrap! (map-get? plot-proposals plot-id) err-not-found))
        )
        (asserts! (>= stacks-block-height (get voting-ends proposal)) err-voting-active)
        (asserts! (not (get executed proposal)) err-already-exists)
        (asserts! (> (get votes-for proposal) (get votes-against proposal)) err-unauthorized)

        (map-set plot-proposals plot-id
            (merge proposal {executed: true, approved: true})
        )

        (ok true)
    )
)

;; Create a character
(define-public (create-character (story-id uint) (name (string-ascii 50)) (description (string-ascii 300)) (token-weight uint))
    (let
        (
            (new-character-id (+ (var-get character-count) u1))
            (story (unwrap! (map-get? stories story-id) err-not-found))
            (user-stake (default-to u0 (map-get? user-story-stakes {user: tx-sender, story-id: story-id})))
        )
        (asserts! (get active story) err-not-found)
        (asserts! (>= user-stake token-weight) err-insufficient-tokens)

        (map-set characters new-character-id {
            story-id: story-id,
            creator: tx-sender,
            name: name,
            description: description,
            active: true,
            token-weight: token-weight
        })

        (var-set character-count new-character-id)
        (ok new-character-id)
    )
)

;; Escrow content for token-based release
(define-public (escrow-content (story-id uint) (content-hash (string-ascii 64)) (unlock-tokens uint))
    (let
        (
            (new-content-id (+ (var-get content-count) u1))
            (story (unwrap! (map-get? stories story-id) err-not-found))
        )
        (asserts! (get active story) err-not-found)
        (asserts! (> unlock-tokens u0) err-invalid-amount)

        (map-set escrowed-content new-content-id {
            story-id: story-id,
            creator: tx-sender,
            content-hash: content-hash,
            unlock-tokens-required: unlock-tokens,
            current-tokens: u0,
            released: false,
            created-at: stacks-block-height
        })

        (var-set content-count new-content-id)
        (ok new-content-id)
    )
)

;; Contribute tokens to unlock content
(define-public (contribute-to-unlock (content-id uint) (amount uint))
    (let
        (
            (content (unwrap! (map-get? escrowed-content content-id) err-not-found))
            (user-balance (get-token-balance tx-sender))
        )
        (asserts! (not (get released content)) err-content-locked)
        (asserts! (>= user-balance amount) err-insufficient-tokens)
        (asserts! (> amount u0) err-invalid-amount)

        ;; Transfer tokens
        (map-set story-tokens tx-sender (- user-balance amount))

        ;; Update content progress
        (map-set escrowed-content content-id
            (merge content {current-tokens: (+ (get current-tokens content) amount)})
        )

        ;; Check if unlocked
        (let ((updated-content (unwrap! (map-get? escrowed-content content-id) err-not-found)))
            (if (>= (get current-tokens updated-content) (get unlock-tokens-required updated-content))
                (map-set escrowed-content content-id
                    (merge updated-content {released: true})
                )
                true
            )
        )

        (ok true)
    )
)

;; Delegate voting power
(define-public (delegate-tokens (story-id uint) (delegate principal))
    (let
        (
            (user-stake (default-to u0 (map-get? user-story-stakes {user: tx-sender, story-id: story-id})))
        )
        (asserts! (> user-stake u0) err-insufficient-tokens)
        (map-set token-delegations
            {delegator: tx-sender, story-id: story-id}
            delegate
        )
        (ok true)
    )
)

;; Read-only functions

(define-read-only (get-token-balance (account principal))
    (default-to u0 (map-get? story-tokens account))
)

(define-read-only (get-story (story-id uint))
    (map-get? stories story-id)
)

(define-read-only (get-plot-proposal (plot-id uint))
    (map-get? plot-proposals plot-id)
)

(define-read-only (get-character (character-id uint))
    (map-get? characters character-id)
)

(define-read-only (get-escrowed-content (content-id uint))
    (map-get? escrowed-content content-id)
)

(define-read-only (get-user-stake (user principal) (story-id uint))
    (default-to u0 (map-get? user-story-stakes {user: user, story-id: story-id}))
)

(define-read-only (get-user-vote (user principal) (plot-id uint))
    (default-to false (map-get? plot-votes {user: user, plot-id: plot-id}))
)

(define-read-only (get-delegation (delegator principal) (story-id uint))
    (map-get? token-delegations {delegator: delegator, story-id: story-id})
)

(define-read-only (get-story-count)
    (var-get story-count)
)

(define-read-only (get-plot-count)
    (var-get plot-count)
)

(define-read-only (get-character-count)
    (var-get character-count)
)

(define-read-only (get-content-count)
    (var-get content-count)
)
