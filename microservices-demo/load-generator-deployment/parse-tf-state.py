#!/usr/bin/env python3

"""
Parse Terraform state to generate Ansible inventory
"""

import json
import os
import sys

def main():
    # Read Terraform state
    try:
        with os.popen('terraform show -json') as f:
            state = json.load(f)
    except Exception as e:
        print(f"Error reading Terraform state: {e}", file=sys.stderr)
        sys.exit(1)

    # Get environment variables
    user_id = os.environ.get('GCP_userID')
    private_key = os.environ.get('GCP_privateKeyFile')

    if not user_id or not private_key:
        print("Error: GCP_userID and GCP_privateKeyFile must be set", file=sys.stderr)
        print("Run: source ./setup.sh", file=sys.stderr)
        sys.exit(1)

    # Extract VM information
    vms = []
    try:
        resources = state['values']['root_module']['resources']
        for resource in resources:
            if resource['type'] == 'google_compute_instance':
                values = resource['values']
                name = values['name']
                public_ip = values['network_interface'][0]['access_config'][0]['nat_ip']
                private_ip = values['network_interface'][0]['network_ip']
                vms.append({
                    'name': name,
                    'public_ip': public_ip,
                    'private_ip': private_ip
                })
    except (KeyError, IndexError) as e:
        print(f"Error parsing Terraform state: {e}", file=sys.stderr)
        sys.exit(1)

    if not vms:
        print("No VMs found in Terraform state", file=sys.stderr)
        sys.exit(1)

    # Generate Ansible inventory
    inventory = "[loadgen]\n"
    for vm in vms:
        inventory += f"{vm['public_ip']} ansible_user={user_id} ansible_ssh_private_key_file={private_key} ansible_python_interpreter=/usr/bin/python3\n"

    # Write inventory file
    with open('hosts', 'w') as f:
        f.write(inventory)

    print("✓ Ansible inventory generated successfully!")
    print(f"  Found {len(vms)} VM(s)")
    for vm in vms:
        print(f"    - {vm['name']}: {vm['public_ip']}")
    print("\nInventory saved to: hosts")

if __name__ == '__main__':
    main()