# Security Notes

This repository is a learning lab. Avoid exposing monitoring services broadly on the public internet.

## AWS Security Group

Recommended inbound rules:

| Port | Purpose | Source |
|---|---|---|
| 22 | SSH | Your current public IP (/32) |
| 3000 | Grafana UI | Your current public IP (/32), VPN or trusted network |
| 9090 | Prometheus UI | Your current public IP (/32), only when required |
| 9100 | Node Exporter metrics | No public ingress rule for this same-host lab |

Prometheus scrapes Node Exporter over `localhost:9100`; port 9100 does not need to be opened in the EC2 Security Group.

## Credentials and secrets

- Change the initial Grafana administrator password.
- Never commit passwords, API tokens, private keys, AWS credentials or sensitive endpoint details.
- Prefer IAM roles over long-lived AWS access keys.
- Store production secrets in an appropriate secret manager.
- Restrict access to Grafana and Prometheus.

## Production hardening considerations

- TLS for browser and service communications.
- Authentication and authorization for monitoring endpoints.
- Private subnets, VPN or a reverse proxy with access controls.
- Alertmanager configuration and tested alert delivery.
- Prometheus retention, storage sizing and backup/recovery strategy.
- Regular security updates and version pinning.
