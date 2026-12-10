
variable "zone" {
  description = "Vespa Cloud zone to bootstrap"
  type = object({
    environment = string,
    region      = string,
    name        = string,
    tag         = string,
    az          = optional(string),
    # Release of the enclave module that produced the zone object, checked
    # against this package's release in terraform_data.validations.
    enclave_release = optional(string),
    # Emitted in place of enclave_release by enclave module releases before
    # 3.0.0. Only used in the error message of that check.
    template_version = optional(string),
  })
}

variable "is_multi_az" {
  description = "Whether this regional module is part of a multi-AZ Vespa zone. Controls the NAT gateway shape: single-AZ NAT gateway when false, AWS Regional NAT gateway (availability_mode=regional) when true."
  type        = bool
  default     = false
  nullable    = false
}

variable "azs" {
  description = "Ordered list of AWS AZ IDs this zone deploys in. Primary AZ at index 0. Reordering the list after apply forces replacement of every per-AZ resource indexed by count, so do not reorder."
  type        = list(string)
  validation {
    condition     = length(var.azs) >= 1
    error_message = "azs must contain at least one AZ ID."
  }
}

variable "primary_ipv4_cidr" {
  description = "Primary /16 CIDR for the VPC."
  type        = string
}

variable "secondary_ipv4_cidrs" {
  description = "List of /16 CIDRs for secondary AZs, aligned with var.azs[1:]. Empty for single-AZ."
  type        = list(string)
  default     = []
  nullable    = false
}

variable "primary_natgw_subnet_id" {
  description = "Subnet ID for the legacy single-AZ NAT gateway. Required when is_multi_az = false; unused otherwise."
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
  description = "Whether to manage an S3 Block Public Access configuration on each bucket this module creates. Do not set this to false unless an organization-wide policy that blocks public access to every S3 bucket prevents applying the configuration; without it, each bucket depends entirely on that policy to stay private. Before applying false, remove the existing configurations from state: see the README."
  type        = bool
  default     = true
  nullable    = false
}
