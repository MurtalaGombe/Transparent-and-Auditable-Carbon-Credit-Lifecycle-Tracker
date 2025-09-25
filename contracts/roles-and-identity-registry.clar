;; title: roles-and-identity-registry
;; version: 1.0.0
;; summary: Access control and organization management for carbon credit lifecycle tracking
;; description: This contract manages organization registration, role assignments, and compliance attestations
;;              for the carbon credit ecosystem. It provides centralized identity management without
;;              cross-contract dependencies, supporting roles like project developer, validator, issuer, buyer, and retiree.

;; traits
;;

;; token definitions
;;

;; constants
;;

;; Error codes for comprehensive error handling
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-ALREADY-EXISTS (err u101))
(define-constant ERR-NOT-FOUND (err u102))
(define-constant ERR-INVALID-ROLE (err u103))
(define-constant ERR-ROLE-ALREADY-ASSIGNED (err u104))
(define-constant ERR-ROLE-NOT-ACTIVE (err u105))
(define-constant ERR-INVALID-STATUS (err u106))
(define-constant ERR-INVALID-COUNTRY-CODE (err u107))
(define-constant ERR-EMPTY-NAME (err u108))

;; Valid organization statuses
(define-constant STATUS-ACTIVE "active")
(define-constant STATUS-SUSPENDED "suspended")
(define-constant STATUS-ARCHIVED "archived")

;; Valid roles in the carbon credit ecosystem
(define-constant ROLE-PROJECT-DEVELOPER "project-developer")
(define-constant ROLE-VALIDATOR "validator")
(define-constant ROLE-ISSUER "issuer")
(define-constant ROLE-BUYER "buyer")
(define-constant ROLE-RETIREE "retiree")

;; data vars
;;

;; Counter for generating unique organization IDs
(define-data-var next-org-id uint u1)

;; List of contract administrators (initially just the deployer)
(define-data-var admins (list 10 principal) (list tx-sender))

;; data maps
;;

;; Organization registry: maps principal to organization data
;; Each organization has a unique ID, name, country code, and status
(define-map orgs principal
  {
    id: uint,
    name: (string-utf8 64),
    country: (string-ascii 2),
    status: (string-ascii 16)
  })

;; Role assignments: maps {org-id, role} to role metadata
;; Tracks when roles were assigned and revoked for audit trails
(define-map org-roles {org-id: uint, role: (string-ascii 24)}
  {
    active: bool,
    assigned-at: uint,
    revoked-at: (optional uint)
  })

;; Compliance attestations: maps org-id to attestation data
;; Stores references to KYC/KYB and compliance proofs
(define-map attestations uint
  {
    attestation-type: (string-ascii 32),
    uri: (string-utf8 128),
    attested-by: principal,
    valid-until: (optional uint),
    created-at: uint
  })

;; Index for organization lookup by ID
(define-map org-by-id uint principal)

;; public functions
;;

;; Register a new organization in the system
;; @param name: Organization name (max 64 UTF-8 characters)
;; @param country: ISO 3166-1 alpha-2 country code (2 ASCII characters)
;; @returns: Organization ID on success
(define-public (register-org (name (string-utf8 64)) (country (string-ascii 2)))
  (let
    (
      (org-id (var-get next-org-id))
      (caller tx-sender)
    )
    (begin
      ;; Validate inputs
      (asserts! (> (len name) u0) ERR-EMPTY-NAME)
      (asserts! (is-eq (len country) u2) ERR-INVALID-COUNTRY-CODE)
      (asserts! (is-none (map-get? orgs caller)) ERR-ALREADY-EXISTS)

      ;; Create organization record
      (map-set orgs caller {
        id: org-id,
        name: name,
        country: country,
        status: STATUS-ACTIVE
      })

      ;; Create reverse lookup
      (map-set org-by-id org-id caller)

      ;; Increment counter
      (var-set next-org-id (+ org-id u1))

      (ok org-id)
    )
  )
)

;; Assign a role to an organization
;; @param org-id: Target organization ID
;; @param role: Role to assign (must be valid role constant)
;; @returns: Success confirmation
(define-public (assign-role (org-id uint) (role (string-ascii 24)))
  (let
    (
      (org-principal (unwrap! (map-get? org-by-id org-id) ERR-NOT-FOUND))
      (role-key {org-id: org-id, role: role})
      (existing-role (map-get? org-roles role-key))
    )
    (begin
      ;; Only admins can assign roles
      (asserts! (is-admin tx-sender) ERR-NOT-AUTHORIZED)

      ;; Validate role
      (asserts! (is-valid-role role) ERR-INVALID-ROLE)

      ;; Check if role is already active
      (asserts!
        (match existing-role
          some-role (not (get active some-role))
          true
        )
        ERR-ROLE-ALREADY-ASSIGNED
      )

      ;; Assign the role
      (map-set org-roles role-key {
        active: true,
        assigned-at: stacks-block-height,
        revoked-at: none
      })

      (ok true)
    )
  )
)

;; Revoke a role from an organization
;; @param org-id: Target organization ID
;; @param role: Role to revoke
;; @returns: Success confirmation
(define-public (revoke-role (org-id uint) (role (string-ascii 24)))
  (let
    (
      (role-key {org-id: org-id, role: role})
      (existing-role (unwrap! (map-get? org-roles role-key) ERR-NOT-FOUND))
    )
    (begin
      ;; Only admins can revoke roles
      (asserts! (is-admin tx-sender) ERR-NOT-AUTHORIZED)

      ;; Check if role is currently active
      (asserts! (get active existing-role) ERR-ROLE-NOT-ACTIVE)

      ;; Revoke the role
      (map-set org-roles role-key {
        active: false,
        assigned-at: (get assigned-at existing-role),
        revoked-at: (some stacks-block-height)
      })

      (ok true)
    )
  )
)

;; Update organization status
;; @param org-id: Target organization ID
;; @param new-status: New status (active, suspended, or archived)
;; @returns: Success confirmation
(define-public (update-org-status (org-id uint) (new-status (string-ascii 16)))
  (let
    (
      (org-principal (unwrap! (map-get? org-by-id org-id) ERR-NOT-FOUND))
      (org-data (unwrap! (map-get? orgs org-principal) ERR-NOT-FOUND))
    )
    (begin
      ;; Only admins can update status
      (asserts! (is-admin tx-sender) ERR-NOT-AUTHORIZED)

      ;; Validate status
      (asserts! (is-valid-status new-status) ERR-INVALID-STATUS)

      ;; Update organization status
      (map-set orgs org-principal (merge org-data {status: new-status}))

      (ok true)
    )
  )
)

;; Add compliance attestation for an organization
;; @param org-id: Target organization ID
;; @param attestation-type: Type of attestation (e.g., "kyc", "kyb", "compliance")
;; @param uri: URI pointing to attestation evidence
;; @param valid-until: Optional expiration block height
;; @returns: Success confirmation
(define-public (add-attestation
  (org-id uint)
  (attestation-type (string-ascii 32))
  (uri (string-utf8 128))
  (valid-until (optional uint)))
  (begin
    ;; Only admins can add attestations
    (asserts! (is-admin tx-sender) ERR-NOT-AUTHORIZED)

    ;; Verify organization exists
    (asserts! (is-some (map-get? org-by-id org-id)) ERR-NOT-FOUND)

    ;; Store attestation
    (map-set attestations org-id {
      attestation-type: attestation-type,
      uri: uri,
      attested-by: tx-sender,
      valid-until: valid-until,
      created-at: stacks-block-height
    })

    (ok true)
  )
)

;; Add a new admin (only existing admins can do this)
;; @param new-admin: Principal to add as admin
;; @returns: Success confirmation
(define-public (add-admin (new-admin principal))
  (let
    (
      (current-admins (var-get admins))
    )
    (begin
      ;; Only existing admins can add new admins
      (asserts! (is-admin tx-sender) ERR-NOT-AUTHORIZED)

      ;; Check if already an admin
      (asserts! (is-none (index-of current-admins new-admin)) ERR-ALREADY-EXISTS)

      ;; Add to admin list (if there's space)
      (var-set admins (unwrap! (as-max-len? (append current-admins new-admin) u10) ERR-NOT-AUTHORIZED))

      (ok true)
    )
  )
)

;; read only functions
;;

;; Get organization data by principal
;; @param org-principal: Organization's principal address
;; @returns: Organization data or none
(define-read-only (get-org (org-principal principal))
  (map-get? orgs org-principal)
)

;; Get organization data by ID
;; @param org-id: Organization ID
;; @returns: Organization data or none
(define-read-only (get-org-by-id (org-id uint))
  (match (map-get? org-by-id org-id)
    some-principal (map-get? orgs some-principal)
    none
  )
)

;; Get role assignment data
;; @param org-id: Organization ID
;; @param role: Role to check
;; @returns: Role assignment data or none
(define-read-only (get-role (org-id uint) (role (string-ascii 24)))
  (map-get? org-roles {org-id: org-id, role: role})
)

;; Check if an organization has an active role
;; @param org-id: Organization ID
;; @param role: Role to check
;; @returns: True if role is active, false otherwise
(define-read-only (has-active-role (org-id uint) (role (string-ascii 24)))
  (match (map-get? org-roles {org-id: org-id, role: role})
    some-role (get active some-role)
    false
  )
)

;; Get attestation data for an organization
;; @param org-id: Organization ID
;; @returns: Attestation data or none
(define-read-only (get-attestation (org-id uint))
  (map-get? attestations org-id)
)

;; Get current admin list
;; @returns: List of admin principals
(define-read-only (get-admins)
  (var-get admins)
)

;; Get next organization ID
;; @returns: Next available organization ID
(define-read-only (get-next-org-id)
  (var-get next-org-id)
)

;; Check if a principal is an admin
;; @param principal: Principal to check
;; @returns: True if principal is an admin, false otherwise
(define-read-only (is-admin (principal principal))
  (is-some (index-of (var-get admins) principal))
)

;; private functions
;;

;; Validate if a role is one of the accepted roles
;; @param role: Role string to validate
;; @returns: True if valid role, false otherwise
(define-private (is-valid-role (role (string-ascii 24)))
  (or
    (is-eq role ROLE-PROJECT-DEVELOPER)
    (or
      (is-eq role ROLE-VALIDATOR)
      (or
        (is-eq role ROLE-ISSUER)
        (or
          (is-eq role ROLE-BUYER)
          (is-eq role ROLE-RETIREE)
        )
      )
    )
  )
)

;; Validate if a status is one of the accepted statuses
;; @param status: Status string to validate
;; @returns: True if valid status, false otherwise
(define-private (is-valid-status (status (string-ascii 16)))
  (or
    (is-eq status STATUS-ACTIVE)
    (or
      (is-eq status STATUS-SUSPENDED)
      (is-eq status STATUS-ARCHIVED)
    )
  )
)

