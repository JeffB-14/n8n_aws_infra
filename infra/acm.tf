data "aws_route53_zone" "primary" {
  name         = var.domain_name
  private_zone = false
}

locals {
  n8n_fqdn = "${var.subdomain}.${var.domain_name}"
}

resource "aws_acm_certificate" "n8n" {
  domain_name       = local.n8n_fqdn
  validation_method = "DNS"

  tags = merge(local.common_tags, {
    Name = "${local.name_prefix}-n8n-cert"
  })

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_route53_record" "n8n_cert_validation" {
  for_each = {
    for dvo in aws_acm_certificate.n8n.domain_validation_options : dvo.domain_name => {
      name  = dvo.resource_record_name
      type  = dvo.resource_record_type
      value = dvo.resource_record_value
    }
  }

  zone_id = data.aws_route53_zone.primary.zone_id
  name    = each.value.name
  type    = each.value.type
  ttl     = 60
  records = [each.value.value]
}

resource "aws_acm_certificate_validation" "n8n" {
  certificate_arn         = aws_acm_certificate.n8n.arn
  validation_record_fqdns = [for r in aws_route53_record.n8n_cert_validation : r.fqdn]
}
