
variable "zone" {
  description = "Vespa Cloud zone to bootstrap"
  type = object({
    environment = string,
    region      = string,
    name        = string,
    tag         = string,
    az          = string,
    # Release of the enclave module that produced this zone object. It must
    # equal the release of the package this module is installed from, which is
    # checked in modules/internal/regional.
    enclave_release = optional(string),
    # Enclave module releases before 3.0.0 emit this in place of
    # enclave_release. It only names that release in the error message and
    # never satisfies the check.
    template_version = optional(string),
  })
  validation {
    condition     = var.zone.az != null
    error_message = "modules/zone is single-AZ and requires zone.az to be set. Multi-AZ zones have a null az; use modules/zone_multi_az for them."
  }
}

variable "zone_ipv4_cidr" {
  description = "CIDR for zone network"
  type        = string
  default     = "10.128.0.0/16"
  validation {
    condition     = try(cidrnetmask(var.zone_ipv4_cidr), null) == "255.255.0.0" && contains(tolist([for x in range(0, 256) : cidrsubnet("10.0.0.8/8", 8, x)]), var.zone_ipv4_cidr)
    error_message = "CIDR for the zone network must be /16 and must be within 10.0.0.0/8"
  }
}

variable "zone_az" {
  description = "Override AWS AZ for Vespa Cloud zone (EXPERIMENTAL)"
  type        = string
  default     = null
  nullable    = true
}

variable "archive_reader_principals" {
  description = "List of ARNs for principals allowed read access to Archive bucket objects"
  type        = list(string)
  default     = []
}

variable "custom_ebs_kms_key_policy" {
  description = "Any custom ebs kms key policy required. This can be to grant account external roles access to the key for agentless scanning or similar. Pass the json output from a `aws_iam_policy_document` data resource as the value"
  type        = string
  default     = null
}

variable "manage_s3_public_access_block" {
  description = "NOT RECOMMENDED to change. Whether to put an S3 Block Public Access configuration on each bucket of the zone. Set to false only if an organization-wide policy enforces S3 Block Public Access and denies setting it per bucket: the buckets then stay private only through that policy. On an existing zone, follow the README steps before setting false, or the plan deletes the existing configurations."
  type        = bool
  default     = true
  nullable    = false
}
