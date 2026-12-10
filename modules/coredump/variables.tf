
variable "zone" {
  description = "Vespa Cloud zone to bootstrap"
  type = object({
    environment = string,
    region      = string,
    name        = string,
  })
}

variable "manage_s3_public_access_block" {
  description = "Whether to manage an S3 Block Public Access configuration on each bucket this module creates. Do not set this to false unless an organization-wide policy that blocks public access to every S3 bucket prevents applying the configuration; without it, each bucket depends entirely on that policy to stay private. Before applying false, remove the existing configurations from state: see the README."
  type        = bool
  default     = true
  nullable    = false
}
