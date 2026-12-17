
variable "zone" {
  description = "Vespa Cloud zone to bootstrap"
  type = object({
    environment = string,
    region      = string,
    name        = string,
  })
}

variable "manage_s3_public_access_block" {
  description = "Whether to put an S3 Block Public Access configuration on each bucket this module creates. Set from the zone modules; see their description."
  type        = bool
  default     = true
  nullable    = false
}
