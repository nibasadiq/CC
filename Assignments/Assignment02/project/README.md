# Assignment 02: Multi-Tier Web Stack with Terraform and Nginx

## Architecture
```mermaid
flowchart TD
  client[Client] -->|HTTPS 443| igw[Internet Gateway] --> proxy[Nginx proxy]
  proxy -->|private HTTP 80| w1[web-1 primary]
  proxy -->|private HTTP 80| w2[web-2 primary]
  proxy -.->|private HTTP 80| w3[web-3 backup]
```

## Prerequisites
Linux Codespace with AWS CLI and Terraform, an AWS lab account, region `ap-southeast-1`, and an SSH key at `~/.ssh/id_ed25519`.

## Deployment
```bash
cp terraform.tfvars.example terraform.tfvars
terraform init
terraform fmt -recursive
terraform validate
terraform plan -out=assignment02.tfplan
terraform apply assignment02.tfplan
```

## Networking
The VPC is defined in the root `main.tf`. Its ID and `default_route_table_id` are passed to the networking module, which creates the public subnet and Internet Gateway and adds `0.0.0.0/0` through the gateway to the VPC's main route table. The subnet uses that table.

## Modules
| Module | Inputs | Outputs |
|---|---|---|
| networking | vpc_id, default_route_table_id, subnet_cidr_block, availability_zone, env_prefix | vpc_id, subnet_id, igw_id, route_table_id |
| security | vpc_id, env_prefix, my_ip | nginx_sg_id, backend_sg_id |
| webserver | env_prefix, instance_name, instance_type, ami_id, availability_zone, subnet_id, security_group_id, public_key, script_path, instance_suffix, common_tags | instance_id, public_ip, private_ip |

## Security groups
| Group | SSH 22 | Web inbound | Outbound |
|---|---|---|---|
| Nginx | Codespace IP /32 | 80 and 443 from anywhere | all |
| Backend | Codespace IP /32 | 80 from the Nginx group only | all |

## Backend configuration
Put the three private IPs (`terraform output configuration_guide`) on port 80 in the `upstream` block of `/etc/nginx/nginx.conf`; only web-3 is `backup`. Then run `sudo nginx -t && sudo systemctl restart nginx`.

## Tests
- Load balancing: repeated requests to `/backend-check`.
- Cache: the same new URL on `/` returns `MISS` then `HIT`.
- Failover: stop `httpd` on web-1 and web-2; web-3 responds.
- Errors and rate limit: `scripts/configure-task6.sh`; a burst returns HTTP 429.
- Health: `scripts/health-check.sh`.

## Logs
`/var/log/nginx/access.log`, `/var/log/nginx/error.log`, `/var/log/cloud-init-output.log`, `~/backend-health.log`.

## Troubleshooting
- 502: check private IPs, `httpd` status and the backend security group.
- SSH timeout: the Codespace IP may have changed; run `terraform plan` and `apply` again.
- Certificate error: copy the certificate again from the current Nginx instance.

## Limitations
The backup test shows that traffic moves to web-3 when both primaries fail. The single Nginx proxy and single Availability Zone remain single points of failure.

## Cleanup
`terraform destroy`, then `terraform state list` should be empty.
