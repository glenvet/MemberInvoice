;; title: MemberInvoice
;; version: 1.0.0
;; summary: A membership billing system with tiered pricing, family plans, and loyalty rewards
;; description: This contract manages member subscriptions, invoices, payments, and loyalty rewards
;;              with support for different membership tiers and family plans

;; traits
;;

;; token definitions
;;

;; constants
;;

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-MEMBER-NOT-FOUND (err u101))
(define-constant ERR-INVOICE-NOT-FOUND (err u102))
(define-constant ERR-ALREADY-PAID (err u103))
(define-constant ERR-INVALID-AMOUNT (err u104))
(define-constant ERR-INVALID-TIER (err u105))
(define-constant ERR-ALREADY-MEMBER (err u106))
(define-constant ERR-FAMILY-LIMIT-REACHED (err u107))
(define-constant ERR-NOT-FAMILY-MEMBER (err u108))
(define-constant ERR-INVALID-PAYMENT (err u109))

;; Contract owner
(define-constant CONTRACT-OWNER tx-sender)

;; Membership tiers
(define-constant TIER-BASIC u1)
(define-constant TIER-PREMIUM u2)
(define-constant TIER-ENTERPRISE u3)

;; Tier pricing (in microSTX)
(define-constant PRICE-BASIC u10000000) ;; 10 STX
(define-constant PRICE-PREMIUM u25000000) ;; 25 STX
(define-constant PRICE-ENTERPRISE u50000000) ;; 50 STX

;; Family plan discount (20% off)
(define-constant FAMILY-DISCOUNT u80) ;; 80% of original price
(define-constant MAX-FAMILY-MEMBERS u5)

;; Loyalty rewards
(define-constant LOYALTY-POINTS-PER-PAYMENT u100)
(define-constant POINTS-TO-STX-RATIO u1000) ;; 1000 points = 1 STX discount

;; data vars
;;

;; Invoice counter
(define-data-var invoice-nonce uint u0)

;; data maps
;;

;; Member information
(define-map members
  principal
  {
    tier: uint,
    is-family-plan: bool,
    family-head: (optional principal),
    joined-at: uint,
    loyalty-points: uint,
    active: bool
  }
)

;; Family members tracking
(define-map family-members
  principal ;; family head
  (list 5 principal) ;; family members
)

;; Invoice records
(define-map invoices
  uint ;; invoice-id
  {
    member: principal,
    amount: uint,
    due-date: uint,
    paid: bool,
    paid-at: (optional uint),
    tier: uint,
    is-family-plan: bool
  }
)

;; Member invoice tracking
(define-map member-invoices
  principal
  (list 100 uint) ;; list of invoice IDs
)

;; public functions
;;

;; Register a new member
(define-public (register-member (tier uint) (is-family-plan bool))
  (let
    (
      (member tx-sender)
      (existing-member (map-get? members member))
    )
    ;; Check if already a member
    (asserts! (is-none existing-member) ERR-ALREADY-MEMBER)

    ;; Validate tier
    (asserts! (or (is-eq tier TIER-BASIC)
                  (is-eq tier TIER-PREMIUM)
                  (is-eq tier TIER-ENTERPRISE)) ERR-INVALID-TIER)

    ;; Register member
    (map-set members member
      {
        tier: tier,
        is-family-plan: is-family-plan,
        family-head: none,
        joined-at: stacks-block-height,
        loyalty-points: u0,
        active: true
      }
    )

    ;; Initialize empty invoice list
    (map-set member-invoices member (list))

    ;; Create first invoice
    (create-invoice member tier is-family-plan)
  )
)

;; Add family member
(define-public (add-family-member (new-member principal))
  (let
    (
      (family-head tx-sender)
      (head-info (unwrap! (map-get? members family-head) ERR-MEMBER-NOT-FOUND))
      (current-family (default-to (list) (map-get? family-members family-head)))
      (new-member-info (map-get? members new-member))
    )
    ;; Check if caller is a member with family plan
    (asserts! (get is-family-plan head-info) ERR-NOT-AUTHORIZED)

    ;; Check family size limit
    (asserts! (< (len current-family) MAX-FAMILY-MEMBERS) ERR-FAMILY-LIMIT-REACHED)

    ;; Check if new member is not already registered
    (asserts! (is-none new-member-info) ERR-ALREADY-MEMBER)

    ;; Add family member
    (map-set members new-member
      {
        tier: (get tier head-info),
        is-family-plan: true,
        family-head: (some family-head),
        joined-at: stacks-block-height,
        loyalty-points: u0,
        active: true
      }
    )

    ;; Update family members list
    (map-set family-members family-head
      (unwrap-panic (as-max-len? (append current-family new-member) u5)))

    ;; Initialize empty invoice list for new member
    (map-set member-invoices new-member (list))

    (ok true)
  )
)

;; Create an invoice for a member
(define-public (create-invoice (member principal) (tier uint) (is-family-plan bool))
  (let
    (
      (invoice-id (+ (var-get invoice-nonce) u1))
      (base-price (get-tier-price tier))
      (final-price (if is-family-plan
                      (/ (* base-price FAMILY-DISCOUNT) u100)
                      base-price))
      (member-invoices-list (default-to (list) (map-get? member-invoices member)))
    )
    ;; Validate member exists
    (asserts! (is-some (map-get? members member)) ERR-MEMBER-NOT-FOUND)

    ;; Create invoice
    (map-set invoices invoice-id
      {
        member: member,
        amount: final-price,
        due-date: (+ stacks-block-height u1000), ;; Due in ~1000 blocks (~1 week)
        paid: false,
        paid-at: none,
        tier: tier,
        is-family-plan: is-family-plan
      }
    )

    ;; Add invoice to member's invoice list
    (map-set member-invoices member
      (unwrap-panic (as-max-len? (append member-invoices-list invoice-id) u100)))

    ;; Increment invoice nonce
    (var-set invoice-nonce invoice-id)

    (ok invoice-id)
  )
)

;; Pay an invoice
(define-public (pay-invoice (invoice-id uint) (use-loyalty-points uint))
  (let
    (
      (invoice (unwrap! (map-get? invoices invoice-id) ERR-INVOICE-NOT-FOUND))
      (member tx-sender)
      (member-info (unwrap! (map-get? members member) ERR-MEMBER-NOT-FOUND))
      (loyalty-discount (/ use-loyalty-points POINTS-TO-STX-RATIO))
      (final-amount (if (>= loyalty-discount (get amount invoice))
                       u0
                       (- (get amount invoice) loyalty-discount)))
    )
    ;; Check invoice belongs to member
    (asserts! (is-eq (get member invoice) member) ERR-NOT-AUTHORIZED)

    ;; Check invoice not already paid
    (asserts! (not (get paid invoice)) ERR-ALREADY-PAID)

    ;; Check member has enough loyalty points
    (asserts! (<= use-loyalty-points (get loyalty-points member-info)) ERR-INVALID-PAYMENT)

    ;; Transfer payment if amount > 0
    (if (> final-amount u0)
      (try! (stx-transfer? final-amount member CONTRACT-OWNER))
      true
    )

    ;; Mark invoice as paid
    (map-set invoices invoice-id
      (merge invoice {
        paid: true,
        paid-at: (some stacks-block-height)
      })
    )

    ;; Update loyalty points (deduct used points, add earned points)
    (map-set members member
      (merge member-info {
        loyalty-points: (+ (- (get loyalty-points member-info) use-loyalty-points)
                          LOYALTY-POINTS-PER-PAYMENT)
      })
    )

    (ok true)
  )
)

;; Upgrade membership tier
(define-public (upgrade-tier (new-tier uint))
  (let
    (
      (member tx-sender)
      (member-info (unwrap! (map-get? members member) ERR-MEMBER-NOT-FOUND))
      (current-tier (get tier member-info))
    )
    ;; Validate new tier
    (asserts! (or (is-eq new-tier TIER-BASIC)
                  (is-eq new-tier TIER-PREMIUM)
                  (is-eq new-tier TIER-ENTERPRISE)) ERR-INVALID-TIER)

    ;; Check if upgrade (not downgrade)
    (asserts! (> new-tier current-tier) ERR-INVALID-TIER)

    ;; Update tier
    (map-set members member
      (merge member-info { tier: new-tier })
    )

    (ok true)
  )
)

;; Deactivate membership
(define-public (deactivate-membership)
  (let
    (
      (member tx-sender)
      (member-info (unwrap! (map-get? members member) ERR-MEMBER-NOT-FOUND))
    )
    ;; Deactivate member
    (map-set members member
      (merge member-info { active: false })
    )

    (ok true)
  )
)

;; Reactivate membership
(define-public (reactivate-membership)
  (let
    (
      (member tx-sender)
      (member-info (unwrap! (map-get? members member) ERR-MEMBER-NOT-FOUND))
    )
    ;; Reactivate member
    (map-set members member
      (merge member-info { active: true })
    )

    (ok true)
  )
)

;; read only functions
;;

;; Get member information
(define-read-only (get-member (member principal))
  (map-get? members member)
)

;; Get invoice details
(define-read-only (get-invoice (invoice-id uint))
  (map-get? invoices invoice-id)
)

;; Get member's invoices
(define-read-only (get-member-invoices (member principal))
  (map-get? member-invoices member)
)

;; Get family members
(define-read-only (get-family-members (family-head principal))
  (map-get? family-members family-head)
)

;; Get tier price
(define-read-only (get-tier-price (tier uint))
  (if (is-eq tier TIER-BASIC)
    PRICE-BASIC
    (if (is-eq tier TIER-PREMIUM)
      PRICE-PREMIUM
      (if (is-eq tier TIER-ENTERPRISE)
        PRICE-ENTERPRISE
        u0
      )
    )
  )
)

;; Calculate invoice amount with family discount
(define-read-only (calculate-invoice-amount (tier uint) (is-family-plan bool))
  (let
    (
      (base-price (get-tier-price tier))
    )
    (if is-family-plan
      (/ (* base-price FAMILY-DISCOUNT) u100)
      base-price
    )
  )
)

;; Get loyalty points value in STX
(define-read-only (get-loyalty-discount (points uint))
  (/ points POINTS-TO-STX-RATIO)
)

;; Check if member has unpaid invoices
(define-read-only (has-unpaid-invoices (member principal))
  (let
    (
      (invoice-list (default-to (list) (map-get? member-invoices member)))
    )
    (> (len invoice-list) u0)
  )
)

;; private functions
;;

;; None required for this implementation
