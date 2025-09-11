;; Decentralized Local Currency Exchange System Contract
;; A comprehensive platform for community currency creation and trading

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-CURRENCY-NOT-FOUND (err u101))
(define-constant ERR-INSUFFICIENT-BALANCE (err u102))
(define-constant ERR-INVALID-AMOUNT (err u103))
(define-constant ERR-PAIR-NOT-FOUND (err u104))
(define-constant ERR-INSUFFICIENT-LIQUIDITY (err u105))
(define-constant ERR-PROPOSAL-NOT-FOUND (err u106))
(define-constant ERR-ALREADY-VOTED (err u107))
(define-constant ERR-PROPOSAL-EXPIRED (err u108))
(define-constant ERR-INVALID-PROPOSAL (err u109))

;; Contract owner
(define-constant CONTRACT-OWNER tx-sender)

;; Exchange fee (0.3%)
(define-constant EXCHANGE-FEE-RATE u30)
(define-constant BASIS-POINTS u10000)

;; Currency status constants
(define-constant STATUS-ACTIVE u0)
(define-constant STATUS-PAUSED u1)

;; Data structures
(define-map local-currencies
  { currency-id: uint }
  {
    creator: principal,
    name: (string-ascii 50),
    symbol: (string-ascii 10),
    total-supply: uint,
    max-supply: uint,
    decimals: uint,
    status: uint,
    created-at: uint
  })

(define-map currency-balances
  { currency-id: uint, holder: principal }
  { balance: uint }
)

(define-map trading-pairs
  { pair-id: uint }
  {
    currency-a: uint,
    currency-b: uint,
    reserve-a: uint,
    reserve-b: uint,
    lp-tokens-total: uint,
    fee-rate: uint,
    active: bool
  })

(define-map governance-proposals
  { proposal-id: uint }
  {
    proposer: principal,
    currency-id: uint,
    proposal-type: (string-ascii 50),
    description: (string-ascii 500),
    new-value: uint,
    votes-for: uint,
    votes-against: uint,
    expiry-block: uint,
    created-at: uint
  })

(define-map user-votes
  { proposal-id: uint, voter: principal }
  { vote: bool, weight: uint }
)

(define-map user-profiles
  { user: principal }
  {
    currencies-created: uint,
    total-trades: uint,
    total-volume: uint,
    governance-reputation: uint,
    join-date: uint
  })

;; Data variables
(define-data-var next-currency-id uint u1)
(define-data-var next-pair-id uint u1)
(define-data-var next-proposal-id uint u1)
(define-data-var total-currencies-created uint u0)
(define-data-var total-trading-volume uint u0)
(define-data-var platform-fee-earnings uint u0)

;; Read-only functions
(define-read-only (get-currency (currency-id uint))
  (map-get? local-currencies { currency-id: currency-id }))

(define-read-only (get-currency-balance (currency-id uint) (holder principal))
  (default-to { balance: u0 }
    (map-get? currency-balances { currency-id: currency-id, holder: holder })))

(define-read-only (get-trading-pair (pair-id uint))
  (map-get? trading-pairs { pair-id: pair-id }))

(define-read-only (get-governance-proposal (proposal-id uint))
  (map-get? governance-proposals { proposal-id: proposal-id }))

(define-read-only (get-user-profile (user principal))
  (map-get? user-profiles { user: user }))

(define-read-only (get-platform-stats)
  {
    total-currencies: (var-get total-currencies-created),
    total-pairs: (var-get next-pair-id),
    total-volume: (var-get total-trading-volume),
    platform-fees: (var-get platform-fee-earnings)
  })

(define-read-only (calculate-swap-output (pair-id uint) (input-amount uint) (input-currency uint))
  (match (get-trading-pair pair-id)
    pair-data (let ((reserve-in (if (is-eq input-currency (get currency-a pair-data))
                                    (get reserve-a pair-data)
                                    (get reserve-b pair-data)))
                    (reserve-out (if (is-eq input-currency (get currency-a pair-data))
                                     (get reserve-b pair-data)
                                     (get reserve-a pair-data)))
                    (fee-rate (get fee-rate pair-data)))
                (if (and (> reserve-in u0) (> reserve-out u0))
                  (let ((input-with-fee (* input-amount (- BASIS-POINTS fee-rate)))
                        (numerator (* input-with-fee reserve-out))
                        (denominator (+ (* reserve-in BASIS-POINTS) input-with-fee)))
                    (some (/ numerator denominator)))
                  none))
    none))

;; Private functions
(define-private (create-user-profile-if-new (user principal))
  (if (is-none (get-user-profile user))
    (map-set user-profiles
      { user: user }
      {
        currencies-created: u0,
        total-trades: u0,
        total-volume: u0,
        governance-reputation: u100,
        join-date: block-height
      })
    false))

(define-private (update-currency-balance (currency-id uint) (holder principal) (new-balance uint))
  (map-set currency-balances
    { currency-id: currency-id, holder: holder }
    { balance: new-balance }))

(define-private (get-balance-or-zero (currency-id uint) (holder principal))
  (get balance (get-currency-balance currency-id holder)))

;; Public functions
(define-public (create-local-currency
  (name (string-ascii 50))
  (symbol (string-ascii 10))
  (initial-supply uint)
  (max-supply uint)
  (decimals uint))
  (let ((currency-id (var-get next-currency-id)))
    (asserts! (> (len name) u0) ERR-INVALID-AMOUNT)
    (asserts! (> (len symbol) u0) ERR-INVALID-AMOUNT)
    (asserts! (> initial-supply u0) ERR-INVALID-AMOUNT)
    (asserts! (>= max-supply initial-supply) ERR-INVALID-AMOUNT)
    (asserts! (<= decimals u18) ERR-INVALID-AMOUNT)
    
    (create-user-profile-if-new tx-sender)
    
    (map-set local-currencies
      { currency-id: currency-id }
      {
        creator: tx-sender,
        name: name,
        symbol: symbol,
        total-supply: initial-supply,
        max-supply: max-supply,
        decimals: decimals,
        status: STATUS-ACTIVE,
        created-at: block-height
      })
    
    ;; Mint initial supply to creator
    (update-currency-balance currency-id tx-sender initial-supply)
    
    ;; Update user profile
    (let ((profile (get-user-profile tx-sender)))
      (if (is-some profile)
        (map-set user-profiles
          { user: tx-sender }
          (merge (unwrap-panic profile) {
            currencies-created: (+ (get currencies-created (unwrap-panic profile)) u1)
          }))
        false))
    
    (var-set next-currency-id (+ currency-id u1))
    (var-set total-currencies-created (+ (var-get total-currencies-created) u1))
    (ok currency-id)))

(define-public (transfer-currency (currency-id uint) (amount uint) (recipient principal))
  (let ((sender-balance (get-balance-or-zero currency-id tx-sender))
        (currency-data (unwrap! (get-currency currency-id) ERR-CURRENCY-NOT-FOUND)))
    
    (asserts! (is-eq (get status currency-data) STATUS-ACTIVE) ERR-NOT-AUTHORIZED)
    (asserts! (>= sender-balance amount) ERR-INSUFFICIENT-BALANCE)
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    
    (create-user-profile-if-new recipient)
    
    (update-currency-balance currency-id tx-sender (- sender-balance amount))
    (update-currency-balance currency-id recipient 
      (+ (get-balance-or-zero currency-id recipient) amount))
    
    (ok true)))

(define-public (create-trading-pair (currency-a uint) (currency-b uint) (fee-rate uint))
  (let ((pair-id (var-get next-pair-id)))
    (asserts! (not (is-eq currency-a currency-b)) ERR-INVALID-AMOUNT)
    (asserts! (<= fee-rate u1000) ERR-INVALID-AMOUNT)
    
    (let ((currency-a-data (unwrap! (get-currency currency-a) ERR-CURRENCY-NOT-FOUND))
          (currency-b-data (unwrap! (get-currency currency-b) ERR-CURRENCY-NOT-FOUND)))
      (asserts! (is-eq (get status currency-a-data) STATUS-ACTIVE) ERR-NOT-AUTHORIZED)
      (asserts! (is-eq (get status currency-b-data) STATUS-ACTIVE) ERR-NOT-AUTHORIZED))
    
    (map-set trading-pairs
      { pair-id: pair-id }
      {
        currency-a: currency-a,
        currency-b: currency-b,
        reserve-a: u0,
        reserve-b: u0,
        lp-tokens-total: u0,
        fee-rate: fee-rate,
        active: true
      })
    
    (var-set next-pair-id (+ pair-id u1))
    (ok pair-id)))

(define-public (add-liquidity (pair-id uint) (amount-a uint) (amount-b uint))
  (let ((pair-data (unwrap! (get-trading-pair pair-id) ERR-PAIR-NOT-FOUND))
        (balance-a (get-balance-or-zero (get currency-a pair-data) tx-sender))
        (balance-b (get-balance-or-zero (get currency-b pair-data) tx-sender)))
    
    (asserts! (get active pair-data) ERR-NOT-AUTHORIZED)
    (asserts! (>= balance-a amount-a) ERR-INSUFFICIENT-BALANCE)
    (asserts! (>= balance-b amount-b) ERR-INSUFFICIENT-BALANCE)
    (asserts! (and (> amount-a u0) (> amount-b u0)) ERR-INVALID-AMOUNT)
    
    ;; Transfer tokens to the pair
    (update-currency-balance (get currency-a pair-data) tx-sender (- balance-a amount-a))
    (update-currency-balance (get currency-b pair-data) tx-sender (- balance-b amount-b))
    
    ;; Update pair reserves
    (map-set trading-pairs
      { pair-id: pair-id }
      (merge pair-data {
        reserve-a: (+ (get reserve-a pair-data) amount-a),
        reserve-b: (+ (get reserve-b pair-data) amount-b),
        lp-tokens-total: (+ (get lp-tokens-total pair-data) (* amount-a amount-b))
      }))
    
    (ok true)))

(define-public (swap-currencies (pair-id uint) (input-currency uint) (input-amount uint) (min-output uint))
  (let ((pair-data (unwrap! (get-trading-pair pair-id) ERR-PAIR-NOT-FOUND))
        (user-balance (get-balance-or-zero input-currency tx-sender)))
    
    (asserts! (get active pair-data) ERR-NOT-AUTHORIZED)
    (asserts! (>= user-balance input-amount) ERR-INSUFFICIENT-BALANCE)
    (asserts! (> input-amount u0) ERR-INVALID-AMOUNT)
    (asserts! (or (is-eq input-currency (get currency-a pair-data))
                  (is-eq input-currency (get currency-b pair-data))) ERR-INVALID-AMOUNT)
    
    (let ((output-amount (unwrap! (calculate-swap-output pair-id input-amount input-currency) 
                                  ERR-INSUFFICIENT-LIQUIDITY)))
      (asserts! (>= output-amount min-output) (err u110))
      
      (let ((output-currency (if (is-eq input-currency (get currency-a pair-data))
                                 (get currency-b pair-data)
                                 (get currency-a pair-data))))
        
        ;; Update balances
        (update-currency-balance input-currency tx-sender (- user-balance input-amount))
        (update-currency-balance output-currency tx-sender 
          (+ (get-balance-or-zero output-currency tx-sender) output-amount))
        
        ;; Update reserves
        (if (is-eq input-currency (get currency-a pair-data))
          (map-set trading-pairs
            { pair-id: pair-id }
            (merge pair-data {
              reserve-a: (+ (get reserve-a pair-data) input-amount),
              reserve-b: (- (get reserve-b pair-data) output-amount)
            }))
          (map-set trading-pairs
            { pair-id: pair-id }
            (merge pair-data {
              reserve-a: (- (get reserve-a pair-data) output-amount),
              reserve-b: (+ (get reserve-b pair-data) input-amount)
            })))
        
        ;; Update trading stats
        (var-set total-trading-volume (+ (var-get total-trading-volume) input-amount))))
    
    (ok true)))

(define-public (create-governance-proposal
  (currency-id uint)
  (proposal-type (string-ascii 50))
  (description (string-ascii 500))
  (new-value uint)
  (voting-period uint))
  (let ((proposal-id (var-get next-proposal-id))
        (currency-data (unwrap! (get-currency currency-id) ERR-CURRENCY-NOT-FOUND))
        (user-balance (get-balance-or-zero currency-id tx-sender)))
    
    (asserts! (> user-balance u1000) ERR-NOT-AUTHORIZED)
    (asserts! (> (len description) u0) ERR-INVALID-PROPOSAL)
    (asserts! (> voting-period u0) ERR-INVALID-PROPOSAL)
    
    (map-set governance-proposals
      { proposal-id: proposal-id }
      {
        proposer: tx-sender,
        currency-id: currency-id,
        proposal-type: proposal-type,
        description: description,
        new-value: new-value,
        votes-for: u0,
        votes-against: u0,
        expiry-block: (+ block-height voting-period),
        created-at: block-height
      })
    
    (var-set next-proposal-id (+ proposal-id u1))
    (ok proposal-id)))

(define-public (vote-on-proposal (proposal-id uint) (support bool))
  (let ((proposal-data (unwrap! (get-governance-proposal proposal-id) ERR-PROPOSAL-NOT-FOUND))
        (user-balance (get-balance-or-zero (get currency-id proposal-data) tx-sender)))
    
    (asserts! (< block-height (get expiry-block proposal-data)) ERR-PROPOSAL-EXPIRED)
    (asserts! (> user-balance u0) ERR-NOT-AUTHORIZED)
    (asserts! (is-none (map-get? user-votes { proposal-id: proposal-id, voter: tx-sender })) ERR-ALREADY-VOTED)
    
    (map-set user-votes
      { proposal-id: proposal-id, voter: tx-sender }
      { vote: support, weight: user-balance })
    
    (map-set governance-proposals
      { proposal-id: proposal-id }
      (merge proposal-data {
        votes-for: (if support 
                      (+ (get votes-for proposal-data) user-balance)
                      (get votes-for proposal-data)),
        votes-against: (if support
                         (get votes-against proposal-data)
                         (+ (get votes-against proposal-data) user-balance))
      }))
    
    (ok true)))

(define-public (get-currency-count)
  (ok (var-get next-currency-id)))

(define-public (get-pair-count)
  (ok (var-get next-pair-id)))

(define-public (get-total-volume)
  (ok (var-get total-trading-volume)))
