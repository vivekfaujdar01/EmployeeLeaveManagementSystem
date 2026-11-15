# Infrastructure as Code, Configuration Management & Monitoring

This directory contains the automation, configuration management, and monitoring assets for the **Employee Management System (EMS)**:

```text
Infrastructure/
├── terraform/                # Infrastructure as Code (AWS EC2, SGs, AMI discovery)
│   ├── provider.tf           # HashiCorp AWS provider declaration
│   ├── variables.tf          # Configurable variables (region, key_name, instance types)
│   ├── main.tf               # EC2 instances and Security Groups
│   ├── outputs.tf            # IP addresses, connection strings & dashboard URLs
│   └── terraform.tfvars.example # Example variable values
├── ansible/                  # Configuration Management & Server Provisioning
│   ├── ansible.cfg           # Ansible configuration (SSH user, keys, host checking)
│   ├── inventory.ini.example # Inventory template for App & Nagios hosts
│   └── playbooks/
│       ├── site.yml                # Master playbook provisioning both servers
│       ├── setup_app_server.yml    # Installs Docker, Compose & Nagios NRPE agent
│       └── setup_nagios_server.yml # Installs Nagios Core, Web UI & server definitions
└── nagios/                   # Continuous Monitoring & Health Checks
    ├── objects/
    │   ├── ems_app_server.cfg # Monitored services (Frontend, Backend /api/health, NRPE metrics)
    │   └── commands.cfg       # NRPE and custom HTTP command definitions
    └── docker-compose.nagios.yml # Instant containerized Nagios Core runner
```

For the comprehensive end-to-end integration and execution guide, see [DEVOPS_INTEGRATION_GUIDE.md](../DEVOPS_INTEGRATION_GUIDE.md).
