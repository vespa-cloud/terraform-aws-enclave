
variable "default_region" {
  description = "Region to default to when resources don't need to be in a specific region"
  type        = string
  default     = "us-east-1"
}

variable "tenant_name" {
  description = "The tenant owner running enclave account"
  type        = string
}

variable "vespa_cloud_account" {
  description = "The account the Vespa Cloud provisioner resides in"
  type        = string
  default     = "332934501266"

  validation {
    condition     = contains(["332934501266", "786426250597"], var.vespa_cloud_account)
    error_message = "The Vespa Cloud account must identify public production (332934501266) or public CD (786426250597)."
  }
}

variable "support_data_access_allowed_until" {
  description = "RFC 3339 UTC timestamp until which Vespa Cloud support-data read access for heap dumps and native core dumps is allowed. Leave null to grant no access."
  type        = string
  default     = null
  nullable    = true

  validation {
    condition     = var.support_data_access_allowed_until == null || can(formatdate("YYYY", var.support_data_access_allowed_until)) && can(regex("Z$", var.support_data_access_allowed_until))
    error_message = "Must be an RFC 3339 UTC timestamp ending in Z, e.g. 2026-07-01T00:00:00Z."
  }
}

variable "all_zones" {
  description = "All AWS Vespa Cloud zones"
  type = list(object({
    environment     = string
    region          = string
    tag             = string
    configserver_az = optional(list(string))
  }))
  default = [
    { environment = "dev", region = "aws-us-east-1c", tag = "dev.aws-use-1c" },
    { environment = "dev", region = "aws-euw1-az1", tag = "dev.aws-euw1-az1" },
    { environment = "test", region = "aws-us-east-1c", tag = "test.aws-use-1c" },
    { environment = "staging", region = "aws-us-east-1c", tag = "staging.aws-use-1c" },
    { environment = "prod", region = "aws-us-east-1c", tag = "prod.aws-use-1c" },
    { environment = "prod", region = "aws-us-east-1", tag = "prod.aws-us-east-1", configserver_az = ["use1-az2", "use1-az4", "use1-az6"] },
    { environment = "prod", region = "aws-use1-az4", tag = "prod.aws-use1-az4" },
    { environment = "prod", region = "aws-use1-az2", tag = "prod.aws-use1-az2" },
    { environment = "prod", region = "aws-use2-az1", tag = "prod.aws-use2-az1" },
    { environment = "prod", region = "aws-use2-az2", tag = "prod.aws-use2-az2" },
    { environment = "prod", region = "aws-use2-az3", tag = "prod.aws-use2-az3" },
    { environment = "prod", region = "aws-us-west-2a", tag = "prod.aws-usw-2a" },
    { environment = "prod", region = "aws-eu-west-1a", tag = "prod.aws-euw-1a" },
    { environment = "prod", region = "aws-eu-west-1", tag = "prod.aws-eu-west-1", configserver_az = ["euw1-az1", "euw1-az2", "euw1-az3"] },
    { environment = "prod", region = "aws-eu-west-2", tag = "prod.aws-eu-west-2", configserver_az = ["euw2-az1", "euw2-az2", "euw2-az3"] },
    { environment = "prod", region = "aws-eu-west-3", tag = "prod.aws-eu-west-3", configserver_az = ["euw3-az1", "euw3-az2", "euw3-az3"] },
    { environment = "prod", region = "aws-ap-northeast-1a", tag = "prod.aws-apne-1a" },
    { environment = "prod", region = "aws-euw1-az1", tag = "prod.aws-euw1-az1" },
    { environment = "prod", region = "aws-euc1-az1", tag = "prod.aws-euc1-az1" },
    { environment = "prod", region = "aws-euc1-az3", tag = "prod.aws-euc1-az3" },
    { environment = "prod", region = "aws-eun1-az1", tag = "prod.aws-eun1-az1" },
    { environment = "prod", region = "aws-apne1-az1", tag = "prod.aws-apne1-az1" },
    { environment = "prod", region = "aws-usw2-az3", tag = "prod.aws-usw2-az3" },
    { environment = "prod", region = "aws-cac1-az1", tag = "prod.aws-cac1-az1" },
    { environment = "prod", region = "aws-cac1-az2", tag = "prod.aws-cac1-az2" },
    { environment = "prod", region = "aws-aps1-az1", tag = "prod.aws-aps1-az1" },
    { environment = "prod", region = "aws-usw2-az2", tag = "prod.aws-usw2-az2" },
    { environment = "prod", region = "aws-cac1-az4", tag = "prod.aws-cac1-az4" },
    { environment = "prod", region = "aws-euc1-az2", tag = "prod.aws-euc1-az2" },
    { environment = "prod", region = "aws-euw1-az3", tag = "prod.aws-euw1-az3" },
    { environment = "prod", region = "aws-apne1-az2", tag = "prod.aws-apne1-az2" },

    # deprecated in favor of dev zone - remove when bumping module to 2.x
    { environment = "perf", region = "aws-us-east-1c", tag = "perf.aws-use-1c" },
  ]
}

variable "az_by_region" {
  description = "Mapping between single-AZ Vespa Cloud region and its AWS Availability Zone ID. Multi-AZ zones do not appear here; their AZs are carried on the zone's configserver_az (and extended per-deployment via the zone_multi_az module's azs variable)."
  type        = map(string)
  default = {
    aws-us-east-1c      = "use1-az6",
    aws-us-west-2a      = "usw2-az1",
    aws-eu-west-1a      = "euw1-az2",
    aws-euw1-az1        = "euw1-az1",
    aws-use2-az3        = "use2-az3",
    aws-use2-az2        = "use2-az2",
    aws-use2-az1        = "use2-az1",
    aws-use1-az4        = "use1-az4",
    aws-use1-az2        = "use1-az2",
    aws-ap-northeast-1a = "apne1-az4",
    aws-euw1-az1        = "euw1-az1",
    aws-euc1-az1        = "euc1-az1",
    aws-euc1-az3        = "euc1-az3",
    aws-eun1-az1        = "eun1-az1",
    aws-apne1-az1       = "apne1-az1",
    aws-usw2-az3        = "usw2-az3",
    aws-cac1-az1        = "cac1-az1",
    aws-cac1-az2        = "cac1-az2",
    aws-cac1-az4        = "cac1-az4",
    aws-aps1-az1        = "aps1-az1",
    aws-usw2-az2        = "usw2-az2",
    aws-euc1-az2        = "euc1-az2",
    aws-euw1-az3        = "euw1-az3",
    aws-apne1-az2       = "apne1-az2",
  }
}
