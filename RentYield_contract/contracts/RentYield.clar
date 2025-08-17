
;; title: RentYield - Synthetic Real Estate Yield Protocol
;; version: 1.0.0
;; summary: A protocol for creating synthetic exposure to real estate assets with rental yield tracking
;; description: RentYield enables users to mint synthetic tokens representing real estate assets,
;;              track rental income, and manage property yields on the Stacks blockchain.

;; traits
;;

;; token definitions
(define-fungible-token rent-yield-token)

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-insufficient-balance (err u104))
(define-constant err-property-exists (err u105))
(define-constant err-property-not-active (err u106))
(define-constant err-invalid-yield (err u107))

;; data vars
(define-data-var total-properties uint u0)
(define-data-var protocol-fee uint u250) ;; 2.5% in basis points
(define-data-var min-property-value uint u100000000) ;; 1000 STX minimum

;; data maps
(define-map properties 
  uint 
  {
    owner: principal,
    property-address: (string-ascii 200),
    total-value: uint,
    rental-income: uint,
    yield-rate: uint, ;; basis points (e.g., 500 = 5%)
    active: bool,
    last-updated: uint
  })

(define-map property-tokens
  uint
  {
    total-supply: uint,
    price-per-token: uint
  })

(define-map user-positions
  {user: principal, property-id: uint}
  {
    token-balance: uint,
    last-claim: uint
  })

(define-map authorized-oracles principal bool)

;; public functions

;; Initialize a new property for synthetic tokenization
(define-public (create-property 
  (property-address (string-ascii 200))
  (total-value uint)
  (initial-yield-rate uint))
  (let 
    (
      (property-id (+ (var-get total-properties) u1))
    )
    (asserts! (>= total-value (var-get min-property-value)) err-invalid-amount)
    (asserts! (<= initial-yield-rate u2000) err-invalid-yield) ;; Max 20% yield
    (asserts! (is-none (map-get? properties property-id)) err-property-exists)
    
    (map-set properties property-id {
      owner: tx-sender,
      property-address: property-address,
      total-value: total-value,
      rental-income: u0,
      yield-rate: initial-yield-rate,
      active: true,
      last-updated: block-height
    })
    
    (map-set property-tokens property-id {
      total-supply: u0,
      price-per-token: u1000000 ;; 10 STX per token initially
    })
    
    (var-set total-properties property-id)
    (ok property-id)
  )
)

;; Mint synthetic tokens for a property
(define-public (mint-property-tokens (property-id uint) (amount uint))
  (let 
    (
      (property (unwrap! (map-get? properties property-id) err-not-found))
      (token-data (unwrap! (map-get? property-tokens property-id) err-not-found))
      (cost (* amount (get price-per-token token-data)))
      (user-position (default-to 
        {token-balance: u0, last-claim: block-height}
        (map-get? user-positions {user: tx-sender, property-id: property-id})))
    )
    (asserts! (get active property) err-property-not-active)
    (asserts! (> amount u0) err-invalid-amount)
    
    ;; Transfer STX from user
    (try! (stx-transfer? cost tx-sender (as-contract tx-sender)))
    
    ;; Mint fungible tokens
    (try! (ft-mint? rent-yield-token amount tx-sender))
    
    ;; Update token supply
    (map-set property-tokens property-id 
      (merge token-data {
        total-supply: (+ (get total-supply token-data) amount)
      }))
    
    ;; Update user position
    (map-set user-positions {user: tx-sender, property-id: property-id}
      (merge user-position {
        token-balance: (+ (get token-balance user-position) amount)
      }))
    
    (ok amount)
  )
)

;; Burn synthetic tokens and receive STX
(define-public (burn-property-tokens (property-id uint) (amount uint))
  (let 
    (
      (property (unwrap! (map-get? properties property-id) err-not-found))
      (token-data (unwrap! (map-get? property-tokens property-id) err-not-found))
      (user-position (unwrap! (map-get? user-positions {user: tx-sender, property-id: property-id}) err-not-found))
      (refund (* amount (get price-per-token token-data)))
    )
    (asserts! (>= (get token-balance user-position) amount) err-insufficient-balance)
    (asserts! (> amount u0) err-invalid-amount)
    
    ;; Burn fungible tokens
    (try! (ft-burn? rent-yield-token amount tx-sender))
    
    ;; Transfer STX back to user
    (try! (as-contract (stx-transfer? refund tx-sender tx-sender)))
    
    ;; Update token supply
    (map-set property-tokens property-id 
      (merge token-data {
        total-supply: (- (get total-supply token-data) amount)
      }))
    
    ;; Update user position
    (map-set user-positions {user: tx-sender, property-id: property-id}
      (merge user-position {
        token-balance: (- (get token-balance user-position) amount)
      }))
    
    (ok refund)
  )
)

;; Update rental income for a property (oracle only)
(define-public (update-rental-income (property-id uint) (new-income uint))
  (let 
    (
      (property (unwrap! (map-get? properties property-id) err-not-found))
    )
    (asserts! (default-to false (map-get? authorized-oracles tx-sender)) err-unauthorized)
    (asserts! (get active property) err-property-not-active)
    
    (map-set properties property-id 
      (merge property {
        rental-income: new-income,
        last-updated: block-height
      }))
    
    (ok true)
  )
)

;; Claim rental yield rewards
(define-public (claim-yield (property-id uint))
  (let 
    (
      (property (unwrap! (map-get? properties property-id) err-not-found))
      (token-data (unwrap! (map-get? property-tokens property-id) err-not-found))
      (user-position (unwrap! (map-get? user-positions {user: tx-sender, property-id: property-id}) err-not-found))
      (blocks-since-claim (- block-height (get last-claim user-position)))
      (user-share (/ (* (get token-balance user-position) u10000) (get total-supply token-data)))
      (total-yield (* (get rental-income property) (get yield-rate property)))
      (user-yield (/ (* total-yield user-share blocks-since-claim) (* u10000 u144))) ;; Rough daily calculation
    )
    (asserts! (get active property) err-property-not-active)
    (asserts! (> (get token-balance user-position) u0) err-insufficient-balance)
    (asserts! (> user-yield u0) err-invalid-amount)
    
    ;; Transfer yield in STX
    (try! (as-contract (stx-transfer? user-yield tx-sender tx-sender)))
    
    ;; Update last claim
    (map-set user-positions {user: tx-sender, property-id: property-id}
      (merge user-position {
        last-claim: block-height
      }))
    
    (ok user-yield)
  )
)

;; Admin functions
(define-public (set-authorized-oracle (oracle principal) (authorized bool))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set authorized-oracles oracle authorized)
    (ok true)
  )
)

(define-public (update-protocol-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-fee u1000) err-invalid-amount) ;; Max 10%
    (var-set protocol-fee new-fee)
    (ok true)
  )
)

(define-public (deactivate-property (property-id uint))
  (let 
    (
      (property (unwrap! (map-get? properties property-id) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set properties property-id 
      (merge property {
        active: false,
        last-updated: block-height
      }))
    
    (ok true)
  )
)

;; read only functions

(define-read-only (get-property (property-id uint))
  (map-get? properties property-id)
)

(define-read-only (get-property-tokens (property-id uint))
  (map-get? property-tokens property-id)
)

(define-read-only (get-user-position (user principal) (property-id uint))
  (map-get? user-positions {user: user, property-id: property-id})
)

(define-read-only (calculate-yield (property-id uint) (user principal))
  (match (map-get? properties property-id)
    property 
    (match (map-get? property-tokens property-id)
      token-data
      (match (map-get? user-positions {user: user, property-id: property-id})
        user-position
        (let 
          (
            (blocks-since-claim (- block-height (get last-claim user-position)))
            (user-share (/ (* (get token-balance user-position) u10000) (get total-supply token-data)))
            (total-yield (* (get rental-income property) (get yield-rate property)))
            (user-yield (/ (* total-yield user-share blocks-since-claim) (* u10000 u144)))
          )
          (ok user-yield)
        )
        err-not-found
      )
      err-not-found
    )
    err-not-found
  )
)

(define-read-only (get-total-properties)
  (var-get total-properties)
)

(define-read-only (is-authorized-oracle (oracle principal))
  (default-to false (map-get? authorized-oracles oracle))
)

(define-read-only (get-protocol-fee)
  (var-get protocol-fee)
)

;; private functions

(define-private (calculate-token-price (property-value uint) (total-supply uint))
  (if (is-eq total-supply u0)
    u1000000 ;; Default price if no tokens minted
    (/ property-value total-supply)
  )
)

;; Initialize contract owner as authorized oracle
(map-set authorized-oracles contract-owner true)
