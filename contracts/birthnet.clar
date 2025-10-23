;; BirthNet - Digital Birth Registry Smart Contract
;; A decentralized system for registering and managing verified birth records

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-input (err u104))
(define-constant err-not-guardian (err u105))
(define-constant err-cannot-remove-primary (err u106))
(define-constant err-already-verified (err u107))
(define-constant err-invalid-date (err u108))

;; Data Variables
(define-data-var total-registrations uint u0)
(define-data-var next-certificate-id uint u1)
(define-data-var contract-paused bool false)

;; Data Maps

;; Main birth record storage - maps identity principal to birth record
(define-map birth-records
  principal
  {
    first-name: (string-ascii 50),
    middle-name: (string-ascii 50),
    last-name: (string-ascii 50),
    birth-timestamp: uint,
    birth-city: (string-ascii 100),
    birth-country: (string-ascii 100),
    gender: (string-ascii 20),
    primary-guardian: principal,
    registration-timestamp: uint,
    certificate-id: uint,
    is-verified: bool,
    guardian-contact: (string-ascii 100)
  }
)

;; Certificate ID to identity mapping for lookups
(define-map certificate-to-identity
  uint
  principal
)

;; Additional guardians for each identity
(define-map additional-guardians
  { identity: principal, guardian: principal }
  { added-at: uint, added-by: principal }
)

;; Access control - who can view which records
(define-map access-control
  { record-owner: principal, accessor: principal }
  { granted-at: uint, granted-by: principal }
)

;; Verification authorities
(define-map verification-authorities
  principal
  bool
)

;; Statistics by country
(define-map country-stats
  (string-ascii 100)
  { total-births: uint, last-updated: uint }
)

;; Guardian record count
(define-map guardian-records
  principal
  uint
)

;; Private Functions

(define-private (is-valid-string (str (string-ascii 50)))
  (> (len str) u0)
)

(define-private (is-valid-long-string (str (string-ascii 100)))
  (> (len str) u0)
)

(define-private (increment-country-stats (country (string-ascii 100)) (current-block uint))
  (let
    (
      (current-stats (default-to 
        { total-births: u0, last-updated: u0 }
        (map-get? country-stats country)
      ))
    )
    (map-set country-stats
      country
      {
        total-births: (+ (get total-births current-stats) u1),
        last-updated: current-block
      }
    )
  )
)

(define-private (increment-guardian-count (guardian principal))
  (let
    (
      (current-count (default-to u0 (map-get? guardian-records guardian)))
    )
    (map-set guardian-records guardian (+ current-count u1))
  )
)

;; Read-Only Functions

(define-read-only (get-birth-record (identity principal))
  (ok (map-get? birth-records identity))
)

(define-read-only (get-record-by-id (certificate-id uint))
  (match (map-get? certificate-to-identity certificate-id)
    identity (get-birth-record identity)
    (err err-not-found)
  )
)

(define-read-only (get-total-registrations)
  (ok (var-get total-registrations))
)

(define-read-only (get-country-statistics (country (string-ascii 100)))
  (ok (map-get? country-stats country))
)

(define-read-only (check-access (record-owner principal) (accessor principal))
  (or
    (is-eq accessor record-owner)
    (is-some (map-get? access-control { record-owner: record-owner, accessor: accessor }))
    (is-guardian-of accessor record-owner)
  )
)

(define-read-only (is-guardian-of (guardian principal) (identity principal))
  (match (map-get? birth-records identity)
    record
      (or
        (is-eq guardian (get primary-guardian record))
        (is-some (map-get? additional-guardians { identity: identity, guardian: guardian }))
      )
    false
  )
)

(define-read-only (get-verification-status (identity principal))
  (match (map-get? birth-records identity)
    record (ok (get is-verified record))
    (err err-not-found)
  )
)

(define-read-only (is-verification-authority (address principal))
  (default-to false (map-get? verification-authorities address))
)

(define-read-only (get-guardian-record-count (guardian principal))
  (ok (default-to u0 (map-get? guardian-records guardian)))
)

(define-read-only (is-contract-paused)
  (ok (var-get contract-paused))
)

;; Public Functions

(define-public (register-birth
    (first-name (string-ascii 50))
    (middle-name (string-ascii 50))
    (last-name (string-ascii 50))
    (birth-timestamp uint)
    (birth-city (string-ascii 100))
    (birth-country (string-ascii 100))
    (gender (string-ascii 20))
    (identity principal)
    (guardian-contact (string-ascii 100))
  )
  (let
    (
      (certificate-id (var-get next-certificate-id))
      (current-time stacks-block-height)
    )
    ;; Validations
    (asserts! (not (var-get contract-paused)) err-unauthorized)
    (asserts! (is-none (map-get? birth-records identity)) err-already-exists)
    (asserts! (is-valid-string first-name) err-invalid-input)
    (asserts! (is-valid-string last-name) err-invalid-input)
    (asserts! (is-valid-long-string birth-city) err-invalid-input)
    (asserts! (is-valid-long-string birth-country) err-invalid-input)
    (asserts! (> birth-timestamp u0) err-invalid-date)
    
    ;; Create birth record
    (map-set birth-records
      identity
      {
        first-name: first-name,
        middle-name: middle-name,
        last-name: last-name,
        birth-timestamp: birth-timestamp,
        birth-city: birth-city,
        birth-country: birth-country,
        gender: gender,
        primary-guardian: tx-sender,
        registration-timestamp: current-time,
        certificate-id: certificate-id,
        is-verified: false,
        guardian-contact: guardian-contact
      }
    )
    
    ;; Map certificate ID to identity
    (map-set certificate-to-identity certificate-id identity)
    
    ;; Update statistics
    (increment-country-stats birth-country current-time)
    (increment-guardian-count tx-sender)
    
    ;; Increment counters
    (var-set next-certificate-id (+ certificate-id u1))
    (var-set total-registrations (+ (var-get total-registrations) u1))
    
    (ok certificate-id)
  )
)

(define-public (add-guardian (identity principal) (new-guardian principal))
  (let
    (
      (record (unwrap! (map-get? birth-records identity) err-not-found))
    )
    ;; Only primary guardian or existing additional guardians can add new guardians
    (asserts! (is-guardian-of tx-sender identity) err-not-guardian)
    (asserts! (not (is-eq new-guardian identity)) err-invalid-input)
    (asserts! (is-none (map-get? additional-guardians { identity: identity, guardian: new-guardian })) err-already-exists)
    
    (map-set additional-guardians
      { identity: identity, guardian: new-guardian }
      { added-at: stacks-block-height, added-by: tx-sender }
    )
    
    (increment-guardian-count new-guardian)
    (ok true)
  )
)

(define-public (remove-guardian (identity principal) (guardian-to-remove principal))
  (let
    (
      (record (unwrap! (map-get? birth-records identity) err-not-found))
    )
    ;; Cannot remove primary guardian
    (asserts! (not (is-eq guardian-to-remove (get primary-guardian record))) err-cannot-remove-primary)
    ;; Only primary guardian can remove other guardians
    (asserts! (is-eq tx-sender (get primary-guardian record)) err-not-guardian)
    (asserts! (is-some (map-get? additional-guardians { identity: identity, guardian: guardian-to-remove })) err-not-found)
    
    (map-delete additional-guardians { identity: identity, guardian: guardian-to-remove })
    (ok true)
  )
)

(define-public (update-contact-info (identity principal) (new-contact (string-ascii 100)))
  (let
    (
      (record (unwrap! (map-get? birth-records identity) err-not-found))
    )
    (asserts! (is-guardian-of tx-sender identity) err-not-guardian)
    (asserts! (is-valid-long-string new-contact) err-invalid-input)
    
    (map-set birth-records
      identity
      (merge record { guardian-contact: new-contact })
    )
    (ok true)
  )
)

(define-public (grant-access (record-owner principal) (accessor principal))
  (begin
    (asserts! (is-guardian-of tx-sender record-owner) err-not-guardian)
    (asserts! (not (is-eq accessor record-owner)) err-invalid-input)
    
    (map-set access-control
      { record-owner: record-owner, accessor: accessor }
      { granted-at: stacks-block-height, granted-by: tx-sender }
    )
    (ok true)
  )
)

(define-public (revoke-access (record-owner principal) (accessor principal))
  (begin
    (asserts! (is-guardian-of tx-sender record-owner) err-not-guardian)
    (map-delete access-control { record-owner: record-owner, accessor: accessor })
    (ok true)
  )
)

(define-public (mark-as-verified (identity principal))
  (let
    (
      (record (unwrap! (map-get? birth-records identity) err-not-found))
    )
    (asserts! (or (is-eq tx-sender contract-owner) (is-verification-authority tx-sender)) err-unauthorized)
    (asserts! (not (get is-verified record)) err-already-verified)
    
    (map-set birth-records
      identity
      (merge record { is-verified: true })
    )
    (ok true)
  )
)

(define-public (add-verification-authority (authority principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set verification-authorities authority true)
    (ok true)
  )
)

(define-public (remove-verification-authority (authority principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-delete verification-authorities authority)
    (ok true)
  )
)

(define-public (toggle-contract-pause)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set contract-paused (not (var-get contract-paused)))
    (ok (var-get contract-paused))
  )
)

;; title: birthnet
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

