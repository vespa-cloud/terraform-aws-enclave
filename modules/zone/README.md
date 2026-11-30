# Zone

In Vespa Cloud each deployment of a Vespa application goes into a
[zone](https://cloud.vespa.ai/en/reference/zones). This module is for zones
contained within a single
[Availability Zone](https://docs.aws.amazon.com/AWSEC2/latest/UserGuide/using-regions-availability-zones.html#concepts-availability-zones)
in AWS, which is the common case. For zones that Vespa Cloud has designated as
multi-AZ, use [`modules/zone_multi_az`](../zone_multi_az) instead.

An Enclave VPC of Vespa Cloud must be located in the same Availability Zone as
the configuration servers managing that Enclave VPC. This ensures that fail-over
between Availability Zones can be maintained and reduces the risk of down time
on the Vespa application.

For each Enclave VPC that is needed, an instance of this module must be
configured.

For this module to work the [top-level module](../../) must also be configured.

```hcl
locals {
  enclave_version = "~> 3.0"
}

module "enclave" {
  source      = "vespa-cloud/enclave/aws"
  version     = local.enclave_version
  tenant_name = "<vespa cloud tenant>"
}

module "zone_prod_us_east_1c" {
  source  = "vespa-cloud/enclave/aws//modules/zone"
  version = local.enclave_version
  zone    = module.enclave.zones.prod.aws_us_east_1c
  providers = {
    aws = aws.us_east_1
  }
}
```

This module must be installed at the same release as the top-level module that
produced its `zone` object, and fails to plan otherwise. See
[Versioning](../../README.md#versioning) in the top-level README.
