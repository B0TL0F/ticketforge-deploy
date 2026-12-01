output "load_balancer_ip" {
  description = "Public IP of the load balancer"
  value       = google_compute_global_address.lb.address
}

output "ansible_control_name" {
  description = "Name of the Ansible control VM"
  value       = google_compute_instance.ansible_control.name
}

output "k3s_server_private_ip" {
  description = "Private IP of the k3s server"
  value       = google_compute_instance.k3s_server.network_interface[0].network_ip
}

output "k3s_agent_group_name" {
  description = "Name of the k3s agent instance group"
  value       = google_compute_instance_group_manager.k3s_agents.name
}

output "zone" {
  description = "Zone of the VMs"
  value       = var.zone
}
