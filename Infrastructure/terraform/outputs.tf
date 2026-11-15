
output "app_server_public_ip" {
  description = "WorkSphere application server public IP"
  value       = aws_instance.app_server.public_ip
}

output "nagios_server_public_ip" {
  description = "Nagios monitoring server public IP"
  value       = aws_instance.nagios_server.public_ip
}

output "frontend_url" {
  description = "WorkSphere frontend application entry point"
  value       = "http://${aws_instance.app_server.public_ip}:5173"
}

output "backend_api_url" {
  description = "Backend API health endpoint"
  value       = "http://${aws_instance.app_server.public_ip}:5000/api/health"
}

output "jenkins_url" {
  description = "Jenkins dashboard entry point"
  value       = "http://${aws_instance.app_server.public_ip}:8080"
}

output "nagios_url" {
  description = "Nagios Core dashboard entry point"
  value       = "http://${aws_instance.nagios_server.public_ip}/nagios4"
}

output "ssh_app_server" {
  description = "SSH command for application server"
  value       = "ssh -i ${pathexpand(var.ssh_private_key_path)} ubuntu@${aws_instance.app_server.public_ip}"
}

output "ssh_nagios_server" {
  description = "SSH command for Nagios server"
  value       = "ssh -i ${pathexpand(var.ssh_private_key_path)} ubuntu@${aws_instance.nagios_server.public_ip}"
}

output "jenkins_tunnel" {
  description = "SSH tunnel for Jenkins dashboard"
  value       = "ssh -i ${pathexpand(var.ssh_private_key_path)} -L 8080:localhost:8080 ubuntu@${aws_instance.app_server.public_ip}"
}

output "nagios_tunnel" {
  description = "SSH tunnel for Nagios dashboard"
  value       = "ssh -i ${pathexpand(var.ssh_private_key_path)} -L 8081:localhost:80 ubuntu@${aws_instance.nagios_server.public_ip}"
}
