
terraform {
  required_providers {
    aws = {
      source = "hashicorp/aws"
    }
  }
}

data "aws_caller_identity" "current" {}

locals {
  bucket_resource_name = "backup-${data.aws_caller_identity.current.account_id}-*"
}

data "aws_iam_policy_document" "provision_policy" {
  #checkov:skip=CKV_AWS_107: "Ensure IAM policies does not allow credentials exposure"
  #checkov:skip=CKV_AWS_109: "Ensure IAM policies does not allow permissions management / resource exposure without constraints"
  #checkov:skip=CKV_AWS_111: "Ensure IAM policies does not allow write access without constraints"
  #checkov:skip=CKV_AWS_356: Remaining statements with 'resources = ["*"]' still need restricting
  policy_id = "provision-policy"

  statement {
    actions = [
      "ec2:AttachVolume",
      "ec2:CreateTags",
      "ec2:CreateVolume",
      "ec2:DeleteTags",
      "ec2:DeleteVolume",
      "ec2:DetachVolume",
      "ec2:ModifyInstanceAttribute",
      // Retargets an instance at a capacity reservation. This is the instance side of the
      // authorization; the reservation side is granted, tag-scoped, in its own statement below
      "ec2:ModifyInstanceCapacityReservationAttributes",
      "ec2:RunInstances",
      "ec2:TerminateInstances"
    ]
    resources = [
      "arn:aws:ec2:*:*:image/*",
      "arn:aws:ec2:*:${data.aws_caller_identity.current.account_id}:instance/*",
      "arn:aws:ec2:*:${data.aws_caller_identity.current.account_id}:network-interface/*",
      "arn:aws:ec2:*:${data.aws_caller_identity.current.account_id}:security-group/*",
      "arn:aws:ec2:*::snapshot/*",
      "arn:aws:ec2:*:${data.aws_caller_identity.current.account_id}:subnet/*",
      "arn:aws:ec2:*:${data.aws_caller_identity.current.account_id}:volume/*",
      "arn:aws:iam::${data.aws_caller_identity.current.account_id}:instance-profile/*",
    ]
    effect = "Allow"
  }

  // Capacity reservations securing host rebuilds: limited to reservations the provisioner manages,
  // identified by the managed-by tag it always sets on creation
  statement {
    actions = [
      "ec2:CreateCapacityReservation",
    ]
    resources = [
      "arn:aws:ec2:*:${data.aws_caller_identity.current.account_id}:capacity-reservation/*",
    ]
    effect = "Allow"
    condition {
      test     = "StringEquals"
      variable = "aws:RequestTag/managed-by"
      values   = ["vespa-cloud-provisioner"]
    }
    // Only reservations with a bounded end date: the provisioner cannot create standing cost
    condition {
      test     = "StringEquals"
      variable = "ec2:EndDateType"
      values   = ["limited"]
    }
  }

  // Tagging a reservation is allowed as part of creating it, and only with the managed-by tag
  statement {
    actions = [
      "ec2:CreateTags",
    ]
    resources = [
      "arn:aws:ec2:*:${data.aws_caller_identity.current.account_id}:capacity-reservation/*",
    ]
    effect = "Allow"
    condition {
      test     = "StringEquals"
      variable = "ec2:CreateAction"
      values   = ["CreateCapacityReservation"]
    }
    condition {
      test     = "StringEquals"
      variable = "aws:RequestTag/managed-by"
      values   = ["vespa-cloud-provisioner"]
    }
  }

  // Tagging an existing reservation is denied outright, so that no other statement can allow it
  statement {
    actions = [
      "ec2:CreateTags",
    ]
    resources = [
      "arn:aws:ec2:*:${data.aws_caller_identity.current.account_id}:capacity-reservation/*",
    ]
    effect = "Deny"
    condition {
      test     = "StringNotEquals"
      variable = "ec2:CreateAction"
      values   = ["CreateCapacityReservation"]
    }
  }

  statement {
    actions = [
      "ec2:CancelCapacityReservation",
      // The reservation side of retargeting an instance: the action authorizes on both the instance
      // (granted above) and the reservation named in the request
      "ec2:ModifyInstanceCapacityReservationAttributes",
    ]
    resources = [
      "arn:aws:ec2:*:${data.aws_caller_identity.current.account_id}:capacity-reservation/*",
    ]
    effect = "Allow"
    condition {
      test     = "StringEquals"
      variable = "aws:ResourceTag/managed-by"
      values   = ["vespa-cloud-provisioner"]
    }
  }

  statement {
    actions   = ["iam:PassRole"]
    resources = [aws_iam_role.vespa_cloud_tenant_host_service.arn]
    effect    = "Allow"
    condition {
      test     = "StringEquals"
      variable = "iam:PassedToService"
      values   = ["ec2.amazonaws.com"]
    }
  }

  statement {
    actions = [
      "kms:CreateGrant",
      "kms:Decrypt",
      "kms:DescribeKey",
      "kms:Encrypt",
      "kms:GenerateDataKeyWithoutPlaintext",
      "kms:ReEncryptFrom",
      "kms:ReEncryptTo",
    ]
    resources = [
      "arn:aws:kms:*:${data.aws_caller_identity.current.account_id}:key/*",
    ]
    effect = "Allow"
    condition {
      test     = "ForAnyValue:StringLike"
      variable = "kms:ResourceAliases"
      values   = ["alias/vespa-*"]
    }
  }

  // AMI key
  statement {
    actions = [
      "kms:CreateGrant",
      "kms:Decrypt",
      "kms:DescribeKey",
      "kms:GenerateDataKeyWithoutPlainText",
      "kms:ReEncryptFrom",
      "kms:ReEncryptTo"
    ]
    resources = [
      "arn:aws:kms:*:${var.vespa_cloud_account}:key/*",
    ]
    effect = "Allow"
  }

  statement {
    actions = [
      "elasticloadbalancing:AddTags",
      "elasticloadbalancing:CreateListener",
      "elasticloadbalancing:CreateLoadBalancer",
      "elasticloadbalancing:CreateTargetGroup",
      "elasticloadbalancing:DeleteListener",
      "elasticloadbalancing:DeleteLoadBalancer",
      "elasticloadbalancing:DeleteTargetGroup",
      "elasticloadbalancing:DeregisterTargets",
      "elasticloadbalancing:DescribeListeners",
      "elasticloadbalancing:DescribeLoadBalancerAttributes",
      "elasticloadbalancing:DescribeLoadBalancers",
      "elasticloadbalancing:DescribeTags",
      "elasticloadbalancing:DescribeTargetGroupAttributes",
      "elasticloadbalancing:DescribeTargetGroups",
      "elasticloadbalancing:DescribeTargetHealth",
      "elasticloadbalancing:ModifyListener",
      "elasticloadbalancing:ModifyListenerAttributes",
      "elasticloadbalancing:ModifyLoadBalancerAttributes",
      "elasticloadbalancing:ModifyTargetGroup",
      "elasticloadbalancing:ModifyTargetGroupAttributes",
      "elasticloadbalancing:RegisterTargets",
      "elasticloadbalancing:RemoveTags",
      "elasticloadbalancing:SetSubnets",
    ]
    resources = ["*"]
    effect    = "Allow"
  }

  statement {
    actions = [
      "ec2:AssignPrivateIpAddresses",
      "ec2:CreateTags",
      "ec2:CreateVpcEndpointServiceConfiguration",
      "ec2:DeleteVpcEndpointServiceConfigurations",
      "ec2:DescribeAccountAttributes",
      "ec2:DescribeAddresses",
      "ec2:DescribeCapacityReservations",
      "ec2:DescribeClassicLinkInstances",
      "ec2:DescribeCoipPools",
      "ec2:DescribeImages",
      "ec2:DescribeInstances",
      "ec2:DescribeInstanceStatus",
      "ec2:DescribeInstanceTypeOfferings",
      "ec2:DescribeInternetGateways",
      "ec2:DescribeNetworkInterfaces",
      "ec2:DescribeRouteTables",
      "ec2:DescribeSecurityGroups",
      "ec2:DescribeSubnets",
      "ec2:DescribeVolumes",
      "ec2:DescribeVpcClassicLink",
      "ec2:DescribeVpcEndpointConnections",
      "ec2:DescribeVpcEndpointServiceConfigurations",
      "ec2:DescribeVpcEndpointServicePermissions",
      "ec2:DescribeVpcPeeringConnections",
      "ec2:DescribeVpcs",
      "ec2:GetCoipPoolUsage",
      "ec2:ModifyVpcEndpointServiceConfiguration",
      "ec2:ModifyVpcEndpointServicePermissions",
      "ec2:RejectVpcEndpointConnections",
      "ec2:StartInstances",
      "ec2:StartVpcEndpointServicePrivateDnsVerification",
    ]
    resources = ["*"]
    effect    = "Allow"
  }

  statement {
    actions   = ["iam:CreateServiceLinkedRole"]
    resources = ["*"]
    effect    = "Allow"
    condition {
      test     = "StringEquals"
      variable = "iam:AWSServiceName"
      values   = ["elasticloadbalancing.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "vespa_cloud_provisioner_role" {
  name        = "vespa-cloud-provisioner"
  description = "Allow config servers to provision resources"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          AWS = "arn:aws:iam::${var.vespa_cloud_account}:role/vespa-cloud-provisioner"
        }
        Action = "sts:AssumeRole"
      }
    ]
  })
  tags = {
    managedby = "vespa-cloud"
  }
}

resource "aws_iam_role_policy_attachment" "provision" {
  role       = aws_iam_role.vespa_cloud_provisioner_role.name
  policy_arn = aws_iam_policy.vespa_cloud_provision_policy.arn
}

resource "aws_iam_role_policy_attachment" "backup" {
  role       = aws_iam_role.vespa_cloud_provisioner_role.name
  policy_arn = aws_iam_policy.vespa_cloud_backup_expiry_policy.arn
}

resource "aws_iam_policy" "vespa_cloud_provision_policy" {
  name   = "vespa-cloud-provisioner-policy"
  policy = data.aws_iam_policy_document.provision_policy.json
  tags = {
    managedby = "vespa-cloud"
  }
}

resource "aws_iam_policy" "vespa_cloud_host_policy" {
  #checkov:skip=CKV_AWS_290: Resource '*' is OK because we have a condition
  name = "vespa-cloud-host-policy"
  policy = jsonencode({
    Version = "2012-10-17",
    Statement = [
      { # Allow hosts to upload to their archive bucket
        Effect = "Allow"
        Action = [
          "s3:PutObject",
          "s3:PutObjectTagging",
        ]
        Resource = "arn:aws:s3:::vespa-archive-*"
      },
      { # Allow hosts to upload encrypted memory dumps to their dump bucket
        Effect = "Allow"
        Action = [
          "s3:PutObject",
          "s3:PutObjectTagging",
        ]
        Resource = "arn:aws:s3:::vespa-coredump-*"
      },
      { # Allow hosts to generate data key to encrypt when uploading to S3 buckets (e.g. archive)
        Effect   = "Allow"
        Action   = "kms:GenerateDataKey"
        Resource = "*"
        Condition = {
          StringLike = {
            "kms:ViaService" : "s3.*.amazonaws.com"
          }
        }
      },
      { # Allow hosts to upload memory dumps with SSE-KMS. Multipart uploads (any dump > a few MB)
        # require kms:Decrypt in addition to kms:GenerateDataKey. This grants no data read
        # access: hosts have no s3:GetObject on the dump buckets.
        Effect = "Allow"
        Action = [
          "kms:Decrypt",
          "kms:GenerateDataKey",
        ]
        Resource = "*"
        Condition = {
          StringLike = {
            "kms:ViaService" : "s3.*.amazonaws.com"
          }
          "ForAnyValue:StringLike" = {
            "kms:ResourceAliases" = "alias/vespa-coredump-key-*"
          }
        }
      },
      { # Allow getting ECR authorization token to download container images
        Effect   = "Allow"
        Action   = "ecr:GetAuthorizationToken"
        Resource = "*"
      },
      { # Allow downloading container images from the system account
        Effect = "Allow"
        Action = [
          "ecr:BatchGetImage",
          "ecr:GetDownloadUrlForLayer",
        ]
        Resource = "arn:aws:ecr:*:${var.vespa_cloud_account}:repository/*"
      },
      { # Allow SSM Default Host Management patch policy to read its config, needed since attaching AmazonSSMManagedInstanceCore directly overrides the permissions SSM would otherwise grant.
        Effect   = "Allow"
        Action   = "s3:GetObject"
        Resource = "arn:aws:s3:::aws-quicksetup-patchpolicy-*"
      }
    ]
  })
  tags = {
    managedby = "vespa-cloud"
  }
}

resource "aws_iam_policy" "vespa_cloud_host_backup_policy" {
  name = "vespa-cloud-host-backup-policy"
  policy = jsonencode({
    Version = "2012-10-17",
    Statement = [
      {
        Sid    = "TenantHostAccess",
        Effect = "Allow",
        Action = [
          "s3:GetObject",
          "s3:PutObject"
        ],
        # Snapshot content is stored under /snapshots/<hostname>/<uuid>/
        Resource = "arn:aws:s3:::${local.bucket_resource_name}/snapshots/*/*/*"
      },
      {
        Sid    = "TenantHostAccessList",
        Effect = "Allow",
        Action = [
          "s3:ListBucket"
        ],
        # Allow node to list files under the snapshot path:
        Condition = {
          "StringLike" : {
            "s3:prefix" : [
              "snapshots/*/*/",
              "snapshots/*/*/*"
            ]
          }
        }
        Resource = "arn:aws:s3:::${local.bucket_resource_name}"
      }
    ]
  })
}

resource "aws_iam_policy" "vespa_cloud_backup_expiry_policy" {
  name = "vespa-cloud-backup-expiry-policy"
  policy = jsonencode({
    Version = "2012-10-17",
    Statement = [
      {
        Sid    = "ConfigServerAccess",
        Effect = "Allow",
        Action = [
          "s3:DeleteObject"
        ],
        Resource = "arn:aws:s3:::${local.bucket_resource_name}/*"
      },
      {
        Sid    = "ConfigServerAccessList",
        Effect = "Allow",
        Action = [
          "s3:ListBucket"
        ],
        Resource = "arn:aws:s3:::${local.bucket_resource_name}"
      }
    ]
  })
}

resource "aws_iam_role" "vespa_cloud_tenant_host_service" {
  name = "vespa.tenant.${var.tenant_name}.aws-${var.account}.tenant-host-service"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = {
      Effect = "Allow"
      Principal = {
        Service = "ec2.amazonaws.com"
      }
      Action = "sts:AssumeRole"
    }
  })

  tags = {
    managedby = "vespa-cloud"
  }
}

resource "aws_iam_role_policy_attachment" "ssm_core" {
  role       = aws_iam_role.vespa_cloud_tenant_host_service.id
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_role_policy_attachment" "host" {
  role       = aws_iam_role.vespa_cloud_tenant_host_service.id
  policy_arn = aws_iam_policy.vespa_cloud_host_policy.arn
}

resource "aws_iam_role_policy_attachment" "host_backup" {
  role       = aws_iam_role.vespa_cloud_tenant_host_service.id
  policy_arn = aws_iam_policy.vespa_cloud_host_backup_policy.arn
}

resource "aws_iam_role" "vespa_cloud_tenant_host_role" {
  name = "vespa.tenant.${var.tenant_name}.aws-${var.account}.tenant-host"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = {
      Effect = "Allow"
      Principal = {
        AWS = aws_iam_role.vespa_cloud_tenant_host_service.arn
      }
      Action = "sts:AssumeRole"
    }
  })
  tags = {
    managedby = "vespa-cloud"
  }
}

resource "aws_iam_instance_profile" "vespa_cloud_tenant_host_service" {
  name = aws_iam_role.vespa_cloud_tenant_host_service.name
  role = aws_iam_role.vespa_cloud_tenant_host_service.name
}
