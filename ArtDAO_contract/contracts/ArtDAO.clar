;; title: ArtDAO
;; version: 1.0.0
;; summary: Community-driven visual arts governance platform
;; description: A decentralized platform for design selection and creative project awards
;;              featuring portfolio-based evaluation and reputation weighting.

;; traits
;;

;; token definitions
;;

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-params (err u104))
(define-constant err-already-voted (err u105))
(define-constant err-proposal-closed (err u106))
(define-constant err-insufficient-reputation (err u107))

;; Minimum reputation required to submit proposals
(define-constant min-reputation-to-propose u10)
;; Voting period in blocks (approximately 24 hours with 10-minute blocks)
(define-constant voting-period u144)

;; data vars
;;
(define-data-var next-proposal-id uint u0)
(define-data-var next-portfolio-id uint u0)

;; data maps
;;

;; Artist profiles with reputation scores
(define-map artists
  principal
  {
    reputation: uint,
    total-proposals: uint,
    successful-proposals: uint,
    joined-at: uint
  }
)

;; Portfolio items for artists
(define-map portfolios
  uint
  {
    artist: principal,
    title: (string-ascii 100),
    description: (string-utf8 500),
    ipfs-hash: (string-ascii 64),
    created-at: uint,
    endorsements: uint
  }
)

;; Artist portfolio mapping
(define-map artist-portfolios
  principal
  (list 50 uint)
)

;; Design proposals
(define-map proposals
  uint
  {
    proposer: principal,
    title: (string-ascii 100),
    description: (string-utf8 1000),
    ipfs-hash: (string-ascii 64),
    created-at: uint,
    ends-at: uint,
    votes-for: uint,
    votes-against: uint,
    total-voting-power: uint,
    status: (string-ascii 20),
    award-amount: uint
  }
)

;; Vote tracking
(define-map votes
  { proposal-id: uint, voter: principal }
  {
    vote: bool,
    voting-power: uint,
    timestamp: uint
  }
)

;; Project awards
(define-map awards
  uint
  {
    proposal-id: uint,
    recipient: principal,
    amount: uint,
    awarded-at: uint,
    claimed: bool
  }
)

;; public functions
;;

;; Register as an artist in the DAO
(define-public (register-artist)
  (let
    (
      (caller tx-sender)
    )
    (asserts! (is-none (map-get? artists caller)) err-already-exists)
    (ok (map-set artists caller {
      reputation: u5,
      total-proposals: u0,
      successful-proposals: u0,
      joined-at: stacks-block-height
    }))
  )
)

;; Add portfolio item
(define-public (add-portfolio-item (title (string-ascii 100)) (description (string-utf8 500)) (ipfs-hash (string-ascii 64)))
  (let
    (
      (caller tx-sender)
      (portfolio-id (var-get next-portfolio-id))
      (artist-data (unwrap! (map-get? artists caller) err-unauthorized))
      (current-portfolios (default-to (list) (map-get? artist-portfolios caller)))
    )
    (asserts! (< (len title) u101) err-invalid-params)
    (asserts! (< (len ipfs-hash) u65) err-invalid-params)

    ;; Create portfolio item
    (map-set portfolios portfolio-id {
      artist: caller,
      title: title,
      description: description,
      ipfs-hash: ipfs-hash,
      created-at: stacks-block-height,
      endorsements: u0
    })

    ;; Add to artist's portfolio list
    (map-set artist-portfolios caller (unwrap-panic (as-max-len? (append current-portfolios portfolio-id) u50)))

    ;; Increment portfolio counter
    (var-set next-portfolio-id (+ portfolio-id u1))

    (ok portfolio-id)
  )
)

;; Endorse a portfolio item (increases artist reputation)
(define-public (endorse-portfolio (portfolio-id uint))
  (let
    (
      (caller tx-sender)
      (portfolio (unwrap! (map-get? portfolios portfolio-id) err-not-found))
      (artist (get artist portfolio))
      (artist-data (unwrap! (map-get? artists artist) err-not-found))
      (endorser-data (unwrap! (map-get? artists caller) err-unauthorized))
    )
    (asserts! (not (is-eq caller artist)) err-invalid-params)

    ;; Update portfolio endorsements
    (map-set portfolios portfolio-id (merge portfolio { endorsements: (+ (get endorsements portfolio) u1) }))

    ;; Increase artist reputation
    (map-set artists artist (merge artist-data { reputation: (+ (get reputation artist-data) u1) }))

    (ok true)
  )
)

;; Submit a design proposal
(define-public (submit-proposal (title (string-ascii 100)) (description (string-utf8 1000)) (ipfs-hash (string-ascii 64)) (award-amount uint))
  (let
    (
      (caller tx-sender)
      (proposal-id (var-get next-proposal-id))
      (artist-data (unwrap! (map-get? artists caller) err-unauthorized))
    )
    (asserts! (>= (get reputation artist-data) min-reputation-to-propose) err-insufficient-reputation)
    (asserts! (< (len title) u101) err-invalid-params)
    (asserts! (< (len ipfs-hash) u65) err-invalid-params)

    ;; Create proposal
    (map-set proposals proposal-id {
      proposer: caller,
      title: title,
      description: description,
      ipfs-hash: ipfs-hash,
      created-at: stacks-block-height,
      ends-at: (+ stacks-block-height voting-period),
      votes-for: u0,
      votes-against: u0,
      total-voting-power: u0,
      status: "active",
      award-amount: award-amount
    })

    ;; Update artist stats
    (map-set artists caller (merge artist-data { total-proposals: (+ (get total-proposals artist-data) u1) }))

    ;; Increment proposal counter
    (var-set next-proposal-id (+ proposal-id u1))

    (ok proposal-id)
  )
)

;; Vote on a proposal (weighted by reputation)
(define-public (vote-on-proposal (proposal-id uint) (vote-for bool))
  (let
    (
      (caller tx-sender)
      (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
      (voter-data (unwrap! (map-get? artists caller) err-unauthorized))
      (voting-power (get reputation voter-data))
    )
    (asserts! (is-none (map-get? votes { proposal-id: proposal-id, voter: caller })) err-already-voted)
    (asserts! (is-eq (get status proposal) "active") err-proposal-closed)
    (asserts! (<= stacks-block-height (get ends-at proposal)) err-proposal-closed)

    ;; Record vote
    (map-set votes { proposal-id: proposal-id, voter: caller } {
      vote: vote-for,
      voting-power: voting-power,
      timestamp: stacks-block-height
    })

    ;; Update proposal vote counts
    (map-set proposals proposal-id (merge proposal {
      votes-for: (if vote-for (+ (get votes-for proposal) voting-power) (get votes-for proposal)),
      votes-against: (if vote-for (get votes-against proposal) (+ (get votes-against proposal) voting-power)),
      total-voting-power: (+ (get total-voting-power proposal) voting-power)
    }))

    (ok true)
  )
)

;; Finalize a proposal after voting period
(define-public (finalize-proposal (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
      (proposer (get proposer proposal))
      (proposer-data (unwrap! (map-get? artists proposer) err-not-found))
    )
    (asserts! (> stacks-block-height (get ends-at proposal)) err-invalid-params)
    (asserts! (is-eq (get status proposal) "active") err-invalid-params)

    ;; Determine if proposal passed (simple majority of voting power)
    (let
      (
        (passed (> (get votes-for proposal) (get votes-against proposal)))
        (new-status (if passed "approved" "rejected"))
      )
      ;; Update proposal status
      (map-set proposals proposal-id (merge proposal { status: new-status }))

      ;; If passed, increase proposer reputation and successful proposal count
      (if passed
        (begin
          (map-set artists proposer (merge proposer-data {
            reputation: (+ (get reputation proposer-data) u3),
            successful-proposals: (+ (get successful-proposals proposer-data) u1)
          }))
          ;; Create award
          (map-set awards proposal-id {
            proposal-id: proposal-id,
            recipient: proposer,
            amount: (get award-amount proposal),
            awarded-at: stacks-block-height,
            claimed: false
          })
        )
        true
      )

      (ok passed)
    )
  )
)

;; Claim award for approved proposal
(define-public (claim-award (proposal-id uint))
  (let
    (
      (caller tx-sender)
      (award (unwrap! (map-get? awards proposal-id) err-not-found))
      (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
    )
    (asserts! (is-eq caller (get recipient award)) err-unauthorized)
    (asserts! (not (get claimed award)) err-invalid-params)
    (asserts! (is-eq (get status proposal) "approved") err-invalid-params)

    ;; Mark award as claimed
    (map-set awards proposal-id (merge award { claimed: true }))

    ;; In a production environment, this would transfer tokens/STX to the recipient
    ;; For now, we just mark it as claimed

    (ok true)
  )
)

;; read only functions
;;

;; Get artist profile
(define-read-only (get-artist (artist principal))
  (ok (map-get? artists artist))
)

;; Get portfolio item
(define-read-only (get-portfolio-item (portfolio-id uint))
  (ok (map-get? portfolios portfolio-id))
)

;; Get artist's portfolio
(define-read-only (get-artist-portfolio (artist principal))
  (ok (map-get? artist-portfolios artist))
)

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
  (ok (map-get? proposals proposal-id))
)

;; Get vote details
(define-read-only (get-vote (proposal-id uint) (voter principal))
  (ok (map-get? votes { proposal-id: proposal-id, voter: voter }))
)

;; Get award details
(define-read-only (get-award (proposal-id uint))
  (ok (map-get? awards proposal-id))
)

;; Get total proposals count
(define-read-only (get-total-proposals)
  (ok (var-get next-proposal-id))
)

;; Get total portfolios count
(define-read-only (get-total-portfolios)
  (ok (var-get next-portfolio-id))
)

;; Check if user has voted on proposal
(define-read-only (has-voted (proposal-id uint) (voter principal))
  (ok (is-some (map-get? votes { proposal-id: proposal-id, voter: voter })))
)

;; Get proposal status with vote results
(define-read-only (get-proposal-results (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal (ok {
      status: (get status proposal),
      votes-for: (get votes-for proposal),
      votes-against: (get votes-against proposal),
      total-voting-power: (get total-voting-power proposal),
      ends-at: (get ends-at proposal),
      is-active: (and (is-eq (get status proposal) "active") (<= stacks-block-height (get ends-at proposal)))
    })
    err-not-found
  )
)

;; private functions
;;
