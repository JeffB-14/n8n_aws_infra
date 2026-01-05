resource "aws_route53_record" "n8n_alias" {
  zone_id = data.aws_route53_zone.primary.zone_id
  name    = local.n8n_fqdn
  type    = "A"

  alias {
    name                   = aws_lb.main.dns_name
    zone_id                = aws_lb.main.zone_id
    evaluate_target_health = true
  }
}
