# DevOps Integration Guide: Terraform, Ansible & Nagios

This guide provides a comprehensive, production-ready roadmap and step-by-step procedure for integrating **Terraform** (Infrastructure as Code), **Ansible** (Configuration Management), and **Nagios** (Continuous Monitoring) into the **Employee Management System (EMS)**.

---

## 1. Architectural Overview & Workflow

The integration connects your current Dockerized Node.js/React stack and Jenkins pipeline into an automated, end-to-end DevOps ecosystem:

```mermaid
flowchart TD
    subgraph Developer & Code
        Dev[Developer] -->|git push| GH[GitHub Repository]
    end

    subgraph Infrastructure_as_Code [1. Infrastructure Provisioning]
        TF[Terraform CLI] -->|Provisions EC2 & SGs| AWS[(AWS Cloud)]
        AWS --> AppEC2[EMS App Server EC2<br/>Ubuntu 24.04 LTS]
        AWS --> NagiosEC2[Nagios Server EC2<br/>Ubuntu 24.04 LTS]
    end

    subgraph Configuration_Management [2. Configuration Management]
        ANS[Ansible Playbooks] -->|Installs Docker, Compose, NRPE| AppEC2
        ANS -->|Installs Nagios Core & Apache| NagiosEC2
    end

    subgraph Continuous_Deployment [3. CI/CD Deployment]
        GH -->|Webhook| JNK[Jenkins CI/CD Pipeline]
        JNK -->|Builds & Runs Containers| DKR[Docker Compose]
        DKR --> FE[Frontend Container :5173]
        DKR --> BE[Backend Container :5000]
    end

    subgraph Continuous_Monitoring [4. Monitoring & Alerting]
        NagiosEC2 -->|HTTP Check :5173| FE
        NagiosEC2 -->|HTTP Check :5000/api/health| BE
        NagiosEC2 -->|NRPE Port 5666: CPU, Disk, Docker| AppEC2
        NagiosEC2 -->|Alerts on Failure| Admin[DevOps Engineer / Email / Slack]
    end
```

### Roles of Each Tool:
1. **Terraform (IaC)**: Automatically provisions the AWS infrastructure (VPC, Security Groups, App EC2 instance, and Nagios EC2 instance).
2. **Ansible (Configuration Management)**: Configures both servers automatically — installing Docker, Docker Compose, user permissions, and the Nagios NRPE agent on the App Server, and installing/configuring Nagios Core on the Monitoring Server.
3. **Jenkins (CI/CD)**: Pulls new commits from GitHub and runs `docker compose up -d --build` to deploy updated Backend and Frontend containers.
4. **Nagios (Observability)**: Continuously probes host system metrics (disk space, CPU load, memory), Docker daemon health, and application HTTP health endpoints (`:5173` for Frontend and `:5000/api/health` for Backend).

---

## 2. Directory Structure Added

All automation and infrastructure code is organized under the `Infrastructure/` directory:

```text
Infrastructure/
├── README.md
├── terraform/                       # Terraform Infrastructure as Code
│   ├── provider.tf                  # AWS provider setup (AWS region)
│   ├── variables.tf                 # Variable declarations (AMI, instance types, keys)
│   ├── main.tf                      # Security Groups & EC2 Instances
│   ├── outputs.tf                   # Public IPs, URLs, and SSH commands
│   └── terraform.tfvars.example     # Input variable template
├── ansible/                         # Ansible Configuration Management
│   ├── ansible.cfg                  # Ansible defaults (SSH user, keys, retry)
│   ├── inventory.ini.example        # Host inventory template
│   └── playbooks/
│       ├── setup_app_server.yml     # Docker, Compose & Nagios NRPE agent setup
│       └── setup_nagios_server.yml  # Nagios Core, Web UI, and host monitors setup
└── nagios/                          # Nagios Object Definitions & Configs
    ├── objects/
    │   ├── ems_app_server.cfg       # Host & service definitions (Health checks)
    │   └── commands.cfg             # Custom Nagios command definitions (NRPE, HTTP)
    └── docker-compose.nagios.yml    # (Optional) Quick Dockerized Nagios runner
```

---

## 3. Step-by-Step Implementation Roadmap

Follow these 4 phases in order to stand up and integrate the entire system.

---

### Phase 1: Infrastructure as Code with Terraform

Terraform creates two EC2 instances with tailored Security Groups:
- **EMS App Server**: Ports `22` (SSH), `80` (HTTP), `443` (HTTPS), `5000` (Backend API), `5173` (Frontend UI), `8080` (Jenkins UI), and `5666` (NRPE from Nagios Server).
- **Nagios Server**: Ports `22` (SSH) and `80` (Nagios Web Dashboard).

#### Step 1.1: Configure AWS CLI & Credentials
Ensure your AWS CLI is authenticated with proper IAM administrative credentials:
```bash
aws configure
# Enter AWS Access Key ID, Secret Access Key, Default region (e.g., eu-north-1)
```

#### Step 1.2: Set Up Variables
Navigate to the Terraform directory and create your `terraform.tfvars`:
```bash
cd Infrastructure/terraform
cp terraform.tfvars.example terraform.tfvars
```
Edit `terraform.tfvars` if needed:
- `aws_region`: AWS region (default `eu-north-1`).
- `key_name`: Name of your existing AWS SSH key pair (e.g., `JenGitDocProject`).
- `app_instance_type`: Default `t3.medium` (or `t2.medium`).
- `nagios_instance_type`: Default `t3.micro` (or `t2.micro`).

#### Step 1.3: Initialize, Plan, and Apply
```bash
# 1. Initialize provider plugins
terraform init

# 2. Preview the resources to be created
terraform plan

# 3. Provision the AWS infrastructure
terraform apply
```
*Type `yes` when prompted.*

#### Step 1.4: Capture Terraform Outputs
Upon completion, Terraform prints the public IP addresses and connection strings:
```bash
terraform output
```
Make note of:
- `app_server_public_ip`
- `nagios_server_public_ip`

---

### Phase 2: Configuration Management with Ansible

Ansible automates server configuration without manual SSH commands.

#### Step 2.1: Populate the Inventory
Navigate to the Ansible directory:
```bash
cd ../ansible
cp inventory.ini.example inventory.ini
```
Edit `inventory.ini` and replace the placeholder IPs with the outputs from Terraform:
```ini
[app_server]
ems_app ansible_host=YOUR_APP_SERVER_PUBLIC_IP ansible_user=ubuntu

[nagios_server]
ems_nagios ansible_host=YOUR_NAGIOS_SERVER_PUBLIC_IP ansible_user=ubuntu

[all:vars]
ansible_python_interpreter=/usr/bin/python3
ansible_ssh_private_key_file=../../JenGitDocProject.pem
nagios_server_ip=YOUR_NAGIOS_SERVER_PUBLIC_IP
```

Make sure your private key file has appropriate permissions:
```bash
chmod 400 ../../JenGitDocProject.pem
```

#### Step 2.2: Test Connectivity
Run an Ansible ping test to verify SSH connectivity to both nodes:
```bash
ansible -i inventory.ini all -m ping
```
*Both hosts should return `SUCCESS` (`"ping": "pong"`).*

#### Step 2.3: Provision Both Servers (or Individually)
You can provision both servers with the master site playbook:
```bash
ansible-playbook -i inventory.ini playbooks/site.yml
```
Or run each playbook individually:

#### Step 2.3a: Configure the EMS Application Server
Run the playbook to install Docker, Docker Compose, and the Nagios NRPE agent:
```bash
ansible-playbook -i inventory.ini playbooks/setup_app_server.yml
```
This playbook automatically:
1. Installs official Docker CE and the `docker-compose-plugin`.
2. Adds the `ubuntu` user to the `docker` group.
3. Installs `nagios-nrpe-server` and monitoring plugins.
4. Restricts NRPE queries to the Nagios Server IP and VPC subnet on port `5666`.
5. Registers custom monitoring commands (`check_disk`, `check_load`, `check_docker`).

#### Step 2.3b: Configure the Nagios Monitoring Server
Run the playbook to configure Nagios Core and register the EMS App Server:
```bash
ansible-playbook -i inventory.ini playbooks/setup_nagios_server.yml
```
This playbook automatically:
1. Installs `nagios4`, `nagios-plugins-contrib`, `nagios-nrpe-plugin`, `apache2`, and `python3-passlib`.
2. Sets the admin credentials for the Nagios Web interface (both Digest and Basic authentication):
   - **Username**: `nagiosadmin`
   - **Default Password**: `adminpassword123` *(change this in `playbooks/setup_nagios_server.yml`)*
3. Deploys custom command definitions (`check_nrpe_custom`, `check_http_port`, `check_http_api`) into `/etc/nagios4/conf.d/commands.cfg`.
4. Deploys the service checks for EMS Application into `/etc/nagios4/conf.d/servers/ems_app_server.cfg`.
5. Validates configuration syntax (`nagios4 -v`) and restarts Nagios & Apache.

---

### Phase 3: Nagios Monitoring & Health Checks

Nagios monitors the EMS application at multiple layers:

| Layer | Service Description | Check Command | Warning / Critical Threshold |
| :--- | :--- | :--- | :--- |
| **Network** | Host PING | `check_ping` | RTA > 100ms, Loss > 20% |
| **Access** | SSH Service | `check_ssh` | Port 22 unreachable |
| **Storage** | Root Disk Usage | `check_nrpe_custom!check_disk` | Free space < 20% (Warn), < 10% (Crit) |
| **Compute** | CPU Load Average | `check_nrpe_custom!check_load` | Load > 5.0, 4.0, 3.0 |
| **Daemon** | Docker Engine | `check_nrpe_custom!check_docker` | Docker daemon process not running |
| **Frontend** | EMS Frontend UI | `check_http_port!5173` | Non-200 HTTP response |
| **Backend** | EMS Backend API | `check_http_api!5000!/api/health!OK` | Status not 200 or response != "OK" |

#### Step 3.1: Access the Nagios Web Interface
Open your browser and navigate to:
```text
http://<YOUR_NAGIOS_SERVER_PUBLIC_IP>/nagios4
```
- **Username**: `nagiosadmin`
- **Password**: `adminpassword123` (or the password configured in Ansible)

Click on **Hosts** or **Services** in the left sidebar to view the live dashboard and real-time status of all EMS checks.

#### Step 3.2: (Optional Alternative) Running Nagios via Docker
If you prefer running Nagios in a container rather than native system packages, an instant Docker Compose file is provided:
```bash
cd Infrastructure/nagios
docker compose -f docker-compose.nagios.yml up -d
```
Access the dashboard at `http://<HOST_IP>/` with username `nagiosadmin` and password `adminpassword123`.

---

### Phase 4: Integrating with Jenkins CI/CD

To make the deployment fully automated across code changes:

1. **Keep the Existing Jenkinsfile Pipeline**:
   The current [`Jenkinsfile`](file:///home/faujdar/Desktop/EManagementS/Jenkinsfile) deploys via Docker Compose:
   ```groovy
   stage('Build and Deploy') {
       steps {
           sh 'docker compose down'
           sh 'docker compose up -d --build'
       }
   }
   ```
2. **Automated Post-Deployment Verification**:
   You can add an explicit stage in `Jenkinsfile` to query the backend health endpoint right after containers start:
   ```groovy
   stage('Verify Application Health') {
       steps {
           echo 'Verifying Backend Health Endpoint...'
           sh 'curl -f http://localhost:5000/api/health || exit 1'
           echo 'Verifying Frontend Web Server...'
           sh 'curl -f http://localhost:5173 || exit 1'
       }
   }
   ```
3. **Continuous Alerting**:
   If an application deployment crashes, runs out of disk, or breaks the `/api/health` endpoint:
   - Nagios detects the failure within 1–2 minutes.
   - Nagios triggers alerts (email or Slack webhook) with the exact failing component.

---

## 4. Verification and Testing Commands

Run these quick checks to ensure each component works properly:

### 1. Test NRPE Check from Nagios Server to App Server:
SSH into the Nagios Server:
```bash
ssh -i "JenGitDocProject.pem" ubuntu@<NAGIOS_SERVER_IP>
```
Run the NRPE plugin test:
```bash
/usr/lib/nagios/plugins/check_nrpe -H <APP_SERVER_IP> -c check_disk
# Expected response: DISK OK - free space: / ...
```

### 2. Test EMS Application Endpoints Manually:
```bash
# Test Frontend
curl -I http://<APP_SERVER_IP>:5173

# Test Backend Health
curl -s http://<APP_SERVER_IP>:5000/api/health
# Expected response: {"status":"OK","message":"Server running"}
```

### 3. Verify Nagios Configuration Syntax:
```bash
sudo nagios4 -v /etc/nagios4/nagios.cfg
# Expected output: Total Warnings: 0, Total Errors: 0
```

---

## 5. Teardown / Cleanup

When you no longer need the provisioned AWS resources, tear them down cleanly to prevent unnecessary cloud costs:

```bash
cd Infrastructure/terraform
terraform destroy
```
*Confirm with `yes` to terminate both EC2 instances and release associated security groups.*
