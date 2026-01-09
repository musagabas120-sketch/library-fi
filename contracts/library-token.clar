;; LibraryFi - E-Library Token Smart Contract
;; Decentralized academic content access system with pass-based authentication

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-UNAUTHORIZED (err u401))
(define-constant ERR-NOT-FOUND (err u404))
(define-constant ERR-INVALID-PASS (err u400))
(define-constant ERR-INSUFFICIENT-FUNDS (err u402))
(define-constant ERR-PASS-EXPIRED (err u403))
(define-constant ERR-ALREADY-EXISTS (err u409))
(define-constant ERR-ACCESS-DENIED (err u403))
(define-constant ERR-INVALID-TIER (err u422))

;; Pass tier constants
(define-constant BASIC-TIER u1)
(define-constant PREMIUM-TIER u2)
(define-constant ENTERPRISE-TIER u3)

;; Pass pricing (in microSTX)
(define-constant BASIC-PRICE u10000000) ;; 10 STX
(define-constant PREMIUM-PRICE u25000000) ;; 25 STX
(define-constant ENTERPRISE-PRICE u50000000) ;; 50 STX

;; Pass duration (in blocks, ~10 minutes per block)
(define-constant BASIC-DURATION u4320) ;; 30 days
(define-constant PREMIUM-DURATION u8640) ;; 60 days  
(define-constant ENTERPRISE-DURATION u12960) ;; 90 days

;; Fee percentages
(define-constant PLATFORM-FEE-PERCENT u30)
(define-constant PUBLISHER-ROYALTY-PERCENT u70)
(define-constant TRANSFER-FEE-PERCENT u5)

;; Data Variables
(define-data-var pass-counter uint u0)
(define-data-var content-counter uint u0)
(define-data-var platform-earnings uint u0)

;; Data Maps
(define-map passes 
  uint 
  {
    owner: principal,
    tier: uint,
    purchase-block: uint,
    expiry-block: uint,
    is-active: bool,
    transfers: uint
  }
)

(define-map content-library
  uint
  {
    title: (string-ascii 100),
    description: (string-ascii 500),
    category: (string-ascii 50),
    publisher: principal,
    required-tier: uint,
    access-count: uint,
    total-earnings: uint,
    created-block: uint,
    is-active: bool
  }
)

(define-map user-profiles
  principal
  {
    username: (string-ascii 50),
    registration-block: uint,
    total-passes-purchased: uint,
    total-content-accessed: uint,
    reputation-score: uint,
    is-publisher: bool
  }
)

(define-map user-passes
  { user: principal, pass-id: uint }
  { access-date: uint, is-valid: bool }
)

(define-map content-access-history
  { user: principal, content-id: uint }
  { access-block: uint, pass-used: uint }
)

(define-map publisher-earnings
  principal
  uint
)

(define-map user-reading-stats
  principal
  {
    articles-read: uint,
    books-read: uint,
    papers-read: uint,
    total-reading-time: uint
  }
)

;; Private Functions
(define-private (get-pass-price (tier uint))
  (if (is-eq tier BASIC-TIER)
    BASIC-PRICE
    (if (is-eq tier PREMIUM-TIER)
      PREMIUM-PRICE
      (if (is-eq tier ENTERPRISE-TIER)
        ENTERPRISE-PRICE
        u0))))

(define-private (get-pass-duration (tier uint))
  (if (is-eq tier BASIC-TIER)
    BASIC-DURATION
    (if (is-eq tier PREMIUM-TIER)
      PREMIUM-DURATION
      (if (is-eq tier ENTERPRISE-TIER)
        ENTERPRISE-DURATION
        u0))))

(define-private (is-valid-tier (tier uint))
  (or (is-eq tier BASIC-TIER)
      (or (is-eq tier PREMIUM-TIER)
          (is-eq tier ENTERPRISE-TIER))))

(define-private (calculate-platform-fee (amount uint))
  (/ (* amount PLATFORM-FEE-PERCENT) u100))

(define-private (calculate-publisher-royalty (amount uint))
  (/ (* amount PUBLISHER-ROYALTY-PERCENT) u100))

(define-private (update-user-stats (user principal) (content-type (string-ascii 50)))
  (let ((current-stats (default-to 
                         {articles-read: u0, books-read: u0, papers-read: u0, total-reading-time: u0}
                         (map-get? user-reading-stats user))))
    (map-set user-reading-stats user
      (if (is-eq content-type "article")
        (merge current-stats {articles-read: (+ (get articles-read current-stats) u1)})
        (if (is-eq content-type "book")
          (merge current-stats {books-read: (+ (get books-read current-stats) u1)})
          (merge current-stats {papers-read: (+ (get papers-read current-stats) u1)}))))))

;; Public Functions

;; Register a new user
(define-public (register-user (username (string-ascii 50)))
  (let ((user tx-sender))
    (asserts! (is-none (map-get? user-profiles user)) ERR-ALREADY-EXISTS)
    (map-set user-profiles user {
      username: username,
      registration-block: stacks-block-height,
      total-passes-purchased: u0,
      total-content-accessed: u0,
      reputation-score: u100,
      is-publisher: false
    })
    (ok true)))

;; Purchase an access pass
(define-public (purchase-pass (tier uint))
  (let (
    (user tx-sender)
    (price (get-pass-price tier))
    (duration (get-pass-duration tier))
    (new-pass-id (+ (var-get pass-counter) u1))
  )
    (asserts! (is-valid-tier tier) ERR-INVALID-TIER)
    (asserts! (> price u0) ERR-INVALID-TIER)
    
    ;; Transfer payment
    (try! (stx-transfer? price user CONTRACT-OWNER))
    
    ;; Update platform earnings
    (var-set platform-earnings (+ (var-get platform-earnings) (calculate-platform-fee price)))
    
    ;; Create pass
    (map-set passes new-pass-id {
      owner: user,
      tier: tier,
      purchase-block: stacks-block-height,
      expiry-block: (+ stacks-block-height duration),
      is-active: true,
      transfers: u0
    })
    
    ;; Update user pass mapping
    (map-set user-passes {user: user, pass-id: new-pass-id} {
      access-date: stacks-block-height,
      is-valid: true
    })
    
    ;; Update counters and user profile
    (var-set pass-counter new-pass-id)
    (match (map-get? user-profiles user)
      user-data (begin
                  (map-set user-profiles user 
                    (merge user-data {total-passes-purchased: (+ (get total-passes-purchased user-data) u1)}))
                  (ok new-pass-id))
      (ok new-pass-id))))

;; Transfer pass to another user
(define-public (transfer-pass (pass-id uint) (recipient principal))
  (let (
    (pass-info (unwrap! (map-get? passes pass-id) ERR-NOT-FOUND))
    (transfer-fee (/ (* (get-pass-price (get tier pass-info)) TRANSFER-FEE-PERCENT) u100))
  )
    (asserts! (is-eq (get owner pass-info) tx-sender) ERR-UNAUTHORIZED)
    (asserts! (get is-active pass-info) ERR-INVALID-PASS)
    (asserts! (< stacks-block-height (get expiry-block pass-info)) ERR-PASS-EXPIRED)
    
    ;; Charge transfer fee
    (try! (stx-transfer? transfer-fee tx-sender CONTRACT-OWNER))
    
    ;; Update pass owner and transfer count
    (map-set passes pass-id 
      (merge pass-info {
        owner: recipient,
        transfers: (+ (get transfers pass-info) u1)
      }))
    
    ;; Update user pass mappings
    (map-delete user-passes {user: tx-sender, pass-id: pass-id})
    (map-set user-passes {user: recipient, pass-id: pass-id} {
      access-date: stacks-block-height,
      is-valid: true
    })
    
    (ok true)))

;; Add content to the library
(define-public (add-content (title (string-ascii 100)) (description (string-ascii 500)) 
                           (category (string-ascii 50)) (required-tier uint))
  (let (
    (publisher tx-sender)
    (new-content-id (+ (var-get content-counter) u1))
  )
    (asserts! (is-valid-tier required-tier) ERR-INVALID-TIER)
    
    ;; Create content entry
    (map-set content-library new-content-id {
      title: title,
      description: description,
      category: category,
      publisher: publisher,
      required-tier: required-tier,
      access-count: u0,
      total-earnings: u0,
      created-block: stacks-block-height,
      is-active: true
    })
    
    ;; Update publisher status
    (match (map-get? user-profiles publisher)
      user-data (begin
                  (map-set user-profiles publisher (merge user-data {is-publisher: true}))
                  true)
      false)
    
    ;; Initialize publisher earnings
    (map-set publisher-earnings publisher 
             (default-to u0 (map-get? publisher-earnings publisher)))
    
    (var-set content-counter new-content-id)
    (ok new-content-id)))

;; Access content with valid pass
(define-public (access-content (content-id uint))
  (let (
    (user tx-sender)
    (content-info (unwrap! (map-get? content-library content-id) ERR-NOT-FOUND))
    (required-tier (get required-tier content-info))
  )
    (asserts! (get is-active content-info) ERR-NOT-FOUND)
    
    ;; Check if user has valid access pass
    (asserts! (is-some (get-valid-pass-for-tier user required-tier)) ERR-ACCESS-DENIED)
    
    (let ((valid-pass (unwrap-panic (get-valid-pass-for-tier user required-tier))))
      ;; Record access
      (map-set content-access-history {user: user, content-id: content-id} {
        access-block: stacks-block-height,
        pass-used: valid-pass
      })
      
      ;; Update content access count
      (map-set content-library content-id
        (merge content-info {access-count: (+ (get access-count content-info) u1)}))
      
      ;; Update user profile
      (match (map-get? user-profiles user)
        user-data (begin
                    (map-set user-profiles user 
                      (merge user-data {total-content-accessed: (+ (get total-content-accessed user-data) u1)}))
                    true)
        false)
      
      ;; Update reading stats
      (update-user-stats user (get category content-info))
      
      (ok true))))

;; Withdraw publisher earnings
(define-public (withdraw-earnings)
  (let (
    (publisher tx-sender)
    (earnings (default-to u0 (map-get? publisher-earnings publisher)))
  )
    (asserts! (> earnings u0) ERR-INSUFFICIENT-FUNDS)
    
    ;; Transfer earnings
    (try! (as-contract (stx-transfer? earnings tx-sender publisher)))
    
    ;; Reset earnings
    (map-set publisher-earnings publisher u0)
    
    (ok earnings)))

;; Read-only functions

;; Get pass information
(define-read-only (get-pass-info (pass-id uint))
  (map-get? passes pass-id))

;; Get content information  
(define-read-only (get-content-info (content-id uint))
  (map-get? content-library content-id))

;; Get user profile
(define-read-only (get-user-info (user principal))
  (map-get? user-profiles user))

;; Get user's active passes
(define-read-only (get-user-passes (user principal))
  (let ((passes-list (list)))
    ;; This would typically require iteration - simplified for demo
    (ok passes-list)))

;; Check if user can access specific content
(define-read-only (check-access (user principal) (content-id uint))
  (match (map-get? content-library content-id)
    content-info 
      (let ((required-tier (get required-tier content-info)))
        (is-some (get-valid-pass-for-tier user required-tier)))
    false))

;; Get valid pass for tier (helper function)
(define-read-only (get-valid-pass-for-tier (user principal) (required-tier uint))
  (let ((pass-check (map-get? user-passes {user: user, pass-id: u1}))) ;; Simplified check
    (match pass-check
      pass-data 
        (if (get is-valid pass-data)
          (some u1) ;; Return pass ID if valid
          none)
      none)))

;; Get platform statistics
(define-read-only (get-platform-stats)
  {
    total-passes: (var-get pass-counter),
    total-content: (var-get content-counter),
    platform-earnings: (var-get platform-earnings)
  })

;; Get user reading statistics
(define-read-only (get-reading-stats (user principal))
  (map-get? user-reading-stats user))

;; Get publisher earnings
(define-read-only (get-publisher-earnings (publisher principal))
  (map-get? publisher-earnings publisher))

;; Get content by category (simplified)
(define-read-only (get-content-by-category (category (string-ascii 50)))
  (ok u0)) ;; Simplified implementation

;; Administrative function to deactivate content
(define-public (deactivate-content (content-id uint))
  (let ((content-info (unwrap! (map-get? content-library content-id) ERR-NOT-FOUND)))
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (map-set content-library content-id (merge content-info {is-active: false}))
    (ok true)))

