;; title: SelectionDAO
;; version: 1.0.0
;; summary: Provider voting contract for supplier and contractor selection
;; description: Multi-criteria evaluation oracle with reputation-weighted voting mechanisms

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-criteria (err u104))
(define-constant err-voting-closed (err u105))
(define-constant err-voting-active (err u106))
(define-constant err-already-voted (err u107))
(define-constant err-invalid-score (err u108))
(define-constant err-no-reputation (err u109))
(define-constant err-proposal-finalized (err u110))

;; Data Variables
(define-data-var next-proposal-id uint u0)
(define-data-var next-provider-id uint u0)
(define-data-var min-reputation-to-vote uint u10)

;; Data Maps

;; Provider Registry
(define-map providers
    { provider-id: uint }
    {
        address: principal,
        name: (string-ascii 100),
        description: (string-utf8 500),
        reputation-score: uint,
        total-votes-received: uint,
        active: bool,
        registered-at: uint
    }
)

(define-map provider-by-address
    { address: principal }
    { provider-id: uint }
)

;; Voter Reputation System
(define-map voter-reputation
    { voter: principal }
    {
        reputation: uint,
        votes-cast: uint,
        votes-validated: uint,
        last-updated: uint
    }
)

;; Proposals for Provider Selection
(define-map proposals
    { proposal-id: uint }
    {
        title: (string-ascii 100),
        description: (string-utf8 500),
        created-by: principal,
        created-at: uint,
        voting-end-block: uint,
        status: (string-ascii 20),
        min-voter-reputation: uint,
        total-votes: uint,
        finalized: bool
    }
)

;; Evaluation Criteria for each Proposal
(define-map proposal-criteria
    { proposal-id: uint, criterion-index: uint }
    {
        name: (string-ascii 50),
        weight: uint,
        max-score: uint
    }
)

;; Votes Cast by Voters
(define-map votes
    { proposal-id: uint, voter: principal, provider-id: uint }
    {
        total-score: uint,
        weighted-score: uint,
        voter-reputation: uint,
        voted-at: uint
    }
)

;; Criteria Scores for each Vote
(define-map vote-criteria-scores
    { proposal-id: uint, voter: principal, provider-id: uint, criterion-index: uint }
    { score: uint }
)

;; Track if a voter has voted on a proposal
(define-map has-voted
    { proposal-id: uint, voter: principal }
    { voted: bool }
)

;; Final Results
(define-map proposal-results
    { proposal-id: uint, provider-id: uint }
    {
        total-weighted-score: uint,
        vote-count: uint,
        average-score: uint
    }
)

;; Read-Only Functions

(define-read-only (get-provider (provider-id uint))
    (map-get? providers { provider-id: provider-id })
)

(define-read-only (get-provider-by-address (address principal))
    (match (map-get? provider-by-address { address: address })
        provider-data (map-get? providers { provider-id: (get provider-id provider-data) })
        none
    )
)

(define-read-only (get-voter-reputation (voter principal))
    (default-to
        { reputation: u0, votes-cast: u0, votes-validated: u0, last-updated: u0 }
        (map-get? voter-reputation { voter: voter })
    )
)

(define-read-only (get-proposal (proposal-id uint))
    (map-get? proposals { proposal-id: proposal-id })
)

(define-read-only (get-proposal-criterion (proposal-id uint) (criterion-index uint))
    (map-get? proposal-criteria { proposal-id: proposal-id, criterion-index: criterion-index })
)

(define-read-only (get-vote (proposal-id uint) (voter principal) (provider-id uint))
    (map-get? votes { proposal-id: proposal-id, voter: voter, provider-id: provider-id })
)

(define-read-only (get-vote-criterion-score (proposal-id uint) (voter principal) (provider-id uint) (criterion-index uint))
    (map-get? vote-criteria-scores {
        proposal-id: proposal-id,
        voter: voter,
        provider-id: provider-id,
        criterion-index: criterion-index
    })
)

(define-read-only (get-proposal-result (proposal-id uint) (provider-id uint))
    (map-get? proposal-results { proposal-id: proposal-id, provider-id: provider-id })
)

(define-read-only (has-voter-voted (proposal-id uint) (voter principal))
    (default-to false
        (get voted (map-get? has-voted { proposal-id: proposal-id, voter: voter }))
    )
)

(define-read-only (is-voting-active (proposal-id uint))
    (match (map-get? proposals { proposal-id: proposal-id })
        proposal (is-eq (get status proposal) "active")
        false
    )
)

(define-read-only (get-next-proposal-id)
    (var-get next-proposal-id)
)

(define-read-only (get-next-provider-id)
    (var-get next-provider-id)
)

;; Public Functions

;; Register a new provider
(define-public (register-provider (name (string-ascii 100)) (description (string-utf8 500)))
    (let
        (
            (provider-id (var-get next-provider-id))
        )
        (asserts! (is-none (map-get? provider-by-address { address: tx-sender })) err-already-exists)

        (map-set providers
            { provider-id: provider-id }
            {
                address: tx-sender,
                name: name,
                description: description,
                reputation-score: u0,
                total-votes-received: u0,
                active: true,
                registered-at: stacks-block-height
            }
        )

        (map-set provider-by-address
            { address: tx-sender }
            { provider-id: provider-id }
        )

        (var-set next-provider-id (+ provider-id u1))
        (ok provider-id)
    )
)

;; Update provider information
(define-public (update-provider (name (string-ascii 100)) (description (string-utf8 500)))
    (let
        (
            (provider-data (unwrap! (map-get? provider-by-address { address: tx-sender }) err-not-found))
            (provider-id (get provider-id provider-data))
            (provider (unwrap! (map-get? providers { provider-id: provider-id }) err-not-found))
        )
        (map-set providers
            { provider-id: provider-id }
            (merge provider { name: name, description: description })
        )
        (ok true)
    )
)

;; Initialize voter reputation (can be called by anyone to start their reputation)
(define-public (initialize-voter-reputation)
    (begin
        (asserts! (is-none (map-get? voter-reputation { voter: tx-sender })) err-already-exists)
        (map-set voter-reputation
            { voter: tx-sender }
            {
                reputation: u10,
                votes-cast: u0,
                votes-validated: u0,
                last-updated: stacks-block-height
            }
        )
        (ok true)
    )
)

;; Create a new proposal for provider selection
(define-public (create-proposal
    (title (string-ascii 100))
    (description (string-utf8 500))
    (voting-duration uint)
    (min-voter-reputation uint)
)
    (let
        (
            (proposal-id (var-get next-proposal-id))
        )
        (map-set proposals
            { proposal-id: proposal-id }
            {
                title: title,
                description: description,
                created-by: tx-sender,
                created-at: stacks-block-height,
                voting-end-block: (+ stacks-block-height voting-duration),
                status: "active",
                min-voter-reputation: min-voter-reputation,
                total-votes: u0,
                finalized: false
            }
        )

        (var-set next-proposal-id (+ proposal-id u1))
        (ok proposal-id)
    )
)

;; Add evaluation criteria to a proposal
(define-public (add-proposal-criterion
    (proposal-id uint)
    (criterion-index uint)
    (name (string-ascii 50))
    (weight uint)
    (max-score uint)
)
    (let
        (
            (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) err-not-found))
        )
        (asserts! (is-eq (get created-by proposal) tx-sender) err-unauthorized)
        (asserts! (is-eq (get status proposal) "active") err-voting-closed)
        (asserts! (> weight u0) err-invalid-criteria)
        (asserts! (> max-score u0) err-invalid-criteria)

        (map-set proposal-criteria
            { proposal-id: proposal-id, criterion-index: criterion-index }
            {
                name: name,
                weight: weight,
                max-score: max-score
            }
        )
        (ok true)
    )
)

;; Cast a vote for a provider on a proposal
(define-public (cast-vote
    (proposal-id uint)
    (provider-id uint)
    (criteria-scores (list 10 uint))
)
    (let
        (
            (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) err-not-found))
            (provider (unwrap! (map-get? providers { provider-id: provider-id }) err-not-found))
            (voter-rep (unwrap! (map-get? voter-reputation { voter: tx-sender }) err-no-reputation))
            (voter-reputation-score (get reputation voter-rep))
        )
        ;; Validations
        (asserts! (is-eq (get status proposal) "active") err-voting-closed)
        (asserts! (< stacks-block-height (get voting-end-block proposal)) err-voting-closed)
        (asserts! (not (has-voter-voted proposal-id tx-sender)) err-already-voted)
        (asserts! (>= voter-reputation-score (get min-voter-reputation proposal)) err-unauthorized)
        (asserts! (get active provider) err-not-found)

        ;; Calculate total score
        (let
            (
                (total-score (fold + criteria-scores u0))
                (weighted-score (* total-score voter-reputation-score))
            )
            (begin
                ;; Record the vote
                (map-set votes
                    { proposal-id: proposal-id, voter: tx-sender, provider-id: provider-id }
                    {
                        total-score: total-score,
                        weighted-score: weighted-score,
                        voter-reputation: voter-reputation-score,
                        voted-at: stacks-block-height
                    }
                )

                ;; Mark that voter has voted
                (map-set has-voted
                    { proposal-id: proposal-id, voter: tx-sender }
                    { voted: true }
                )

                ;; Store individual criteria scores using fold
                (fold store-criterion-score-fold
                    (list
                        {score: (default-to u0 (element-at? criteria-scores u0)), index: u0}
                        {score: (default-to u0 (element-at? criteria-scores u1)), index: u1}
                        {score: (default-to u0 (element-at? criteria-scores u2)), index: u2}
                        {score: (default-to u0 (element-at? criteria-scores u3)), index: u3}
                        {score: (default-to u0 (element-at? criteria-scores u4)), index: u4}
                        {score: (default-to u0 (element-at? criteria-scores u5)), index: u5}
                        {score: (default-to u0 (element-at? criteria-scores u6)), index: u6}
                        {score: (default-to u0 (element-at? criteria-scores u7)), index: u7}
                        {score: (default-to u0 (element-at? criteria-scores u8)), index: u8}
                        {score: (default-to u0 (element-at? criteria-scores u9)), index: u9}
                    )
                    {p-id: proposal-id, prov-id: provider-id, v: tx-sender}
                )

                ;; Update proposal vote count
                (map-set proposals
                    { proposal-id: proposal-id }
                    (merge proposal { total-votes: (+ (get total-votes proposal) u1) })
                )

                ;; Update voter stats
                (map-set voter-reputation
                    { voter: tx-sender }
                    (merge voter-rep {
                        votes-cast: (+ (get votes-cast voter-rep) u1),
                        last-updated: stacks-block-height
                    })
                )

                ;; Update provider votes received
                (map-set providers
                    { provider-id: provider-id }
                    (merge provider {
                        total-votes-received: (+ (get total-votes-received provider) u1)
                    })
                )

                ;; Update results
                (try! (update-proposal-results proposal-id provider-id weighted-score))

                (ok true)
            )
        )
    )
)

;; Finalize a proposal and close voting
(define-public (finalize-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) err-not-found))
        )
        (asserts! (is-eq (get created-by proposal) tx-sender) err-unauthorized)
        (asserts! (not (get finalized proposal)) err-proposal-finalized)
        (asserts! (or
            (>= stacks-block-height (get voting-end-block proposal))
            (is-eq tx-sender contract-owner)
        ) err-voting-active)

        (map-set proposals
            { proposal-id: proposal-id }
            (merge proposal {
                status: "finalized",
                finalized: true
            })
        )
        (ok true)
    )
)

;; Update voter reputation (can be called by contract owner based on vote validation)
(define-public (update-voter-reputation-score (voter principal) (new-reputation uint))
    (let
        (
            (voter-rep (unwrap! (map-get? voter-reputation { voter: voter }) err-not-found))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)

        (map-set voter-reputation
            { voter: voter }
            (merge voter-rep {
                reputation: new-reputation,
                last-updated: stacks-block-height
            })
        )
        (ok true)
    )
)

;; Validate a voter's votes (increases their reputation)
(define-public (validate-voter-votes (voter principal))
    (let
        (
            (voter-rep (unwrap! (map-get? voter-reputation { voter: voter }) err-not-found))
            (new-validated (+ (get votes-validated voter-rep) u1))
            (reputation-increase (/ new-validated u5))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)

        (map-set voter-reputation
            { voter: voter }
            (merge voter-rep {
                votes-validated: new-validated,
                reputation: (+ (get reputation voter-rep) reputation-increase),
                last-updated: stacks-block-height
            })
        )
        (ok true)
    )
)

;; Update minimum reputation required to vote
(define-public (set-min-reputation-to-vote (new-min uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (var-set min-reputation-to-vote new-min)
        (ok true)
    )
)

;; Private Functions

;; Helper for storing criterion scores using fold
(define-private (store-criterion-score-fold
    (score-item {score: uint, index: uint})
    (context {p-id: uint, prov-id: uint, v: principal})
)
    (begin
        (if (> (get score score-item) u0)
            (map-set vote-criteria-scores
                {
                    proposal-id: (get p-id context),
                    voter: (get v context),
                    provider-id: (get prov-id context),
                    criterion-index: (get index score-item)
                }
                { score: (get score score-item) }
            )
            false
        )
        context
    )
)

;; Update aggregated proposal results
(define-private (update-proposal-results
    (proposal-id uint)
    (provider-id uint)
    (weighted-score uint)
)
    (let
        (
            (current-result (default-to
                { total-weighted-score: u0, vote-count: u0, average-score: u0 }
                (map-get? proposal-results { proposal-id: proposal-id, provider-id: provider-id })
            ))
            (new-total (+ (get total-weighted-score current-result) weighted-score))
            (new-count (+ (get vote-count current-result) u1))
            (new-average (/ new-total new-count))
        )
        (map-set proposal-results
            { proposal-id: proposal-id, provider-id: provider-id }
            {
                total-weighted-score: new-total,
                vote-count: new-count,
                average-score: new-average
            }
        )
        (ok true)
    )
)
