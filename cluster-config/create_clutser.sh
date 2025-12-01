# instance setup
# using jammy since hashicorp commands are jammy supported
multipass launch jammy --name nomad-server --memory 2G --disk 4G
multipass launch jammy --name consul-server --memory 2G --disk 4G
multipass launch jammy --name nomad-consul-client --memory 2G --disk 4G


############# nomad cluster setup #################
# Enter VM
multipass shell nomad-server

# Install HashiCorp GPG key
curl -fsSL https://apt.releases.hashicorp.com/gpg \
| sudo gpg --dearmor -o /usr/share/keyrings/hashicorp-archive-keyring.gpg

# Add repository (Jammy)
echo "deb [signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] https://apt.releases.hashicorp.com jammy main" \
| sudo tee /etc/apt/sources.list.d/hashicorp.list > /dev/null

# Update and install Nomad
sudo apt update
sudo apt install nomad -y

exit


# Transfer your JSON config into VM
multipass transfer cluster-config/nomad/nomad-server.json nomad-server:/home/ubuntu/nomad-server.json

# Back into VM
multipass shell nomad-server

# Move config into correct directory
sudo mkdir -p /etc/nomad.d
sudo mv /home/ubuntu/nomad-server.json /etc/nomad.d/server.json

# Fix permissions
sudo chown root:nomad /etc/nomad.d/server.json
sudo chmod 640 /etc/nomad.d/server.json
sudo chmod 750 /etc/nomad.d

# Create Nomad data directory
sudo mkdir -p /opt/nomad
sudo chown -R nomad:nomad /opt/nomad
sudo chmod 750 /opt/nomad

# Enable + start
sudo systemctl enable nomad
sudo systemctl start nomad

# Print Nomad UI URL
echo "Nomad UI: http://$(hostname -I | awk '{print $1}'):4646"

exit


########### consul cluster setup ###############
multipass shell consul-server

curl -fsSL https://apt.releases.hashicorp.com/gpg \
| sudo gpg --dearmor -o /usr/share/keyrings/hashicorp-archive-keyring.gpg


echo "deb [signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] https://apt.releases.hashicorp.com jammy main" \
| sudo tee /etc/apt/sources.list.d/hashicorp.list > /dev/null


sudo apt update

sudo apt install consul -y

exit

multipass transfer cluster-config/consul/consul-server.json consul-server:/home/ubuntu/consul-server.json

multipass shell consul-server

sudo mkdir -p /etc/consul.d
sudo mv /home/ubuntu/consul-server.json /etc/consul.d/server.json
sudo chmod 640 /etc/consul.d/server.json

sudo mkdir -p /opt/consul
sudo chown -R consul:consul /opt/consul
sudo chmod 750 /opt/consul

sudo chown -R root:consul /etc/consul.d
sudo chmod 750 /etc/consul.d
sudo chmod 640 /etc/consul.d/server.json

sudo systemctl enable consul
sudo systemctl start consul

echo "Visit Consul UI at: http://$(hostname -I | awk '{print $1}'):8500"

exit

# nomad + consul client worker setup
multipass shell nomad-consul-client

curl -fsSL https://apt.releases.hashicorp.com/gpg \
| sudo gpg --dearmor -o /usr/share/keyrings/hashicorp-archive-keyring.gpg

echo "deb [signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] https://apt.releases.hashicorp.com jammy main" \
| sudo tee /etc/apt/sources.list.d/hashicorp.list > /dev/null

sudo apt update
sudo apt install consul nomad -y

exit


multipass transfer cluster-config/consul/consul-client.json nomad-consul-client:/home/ubuntu/consul-client.json

multipass transfer cluster-config/nomad/nomad-client.json nomad-consul-client:/home/ubuntu/nomad-client.json


multipass shell nomad-consul-client

# move Consul client config
sudo mkdir -p /etc/consul.d
sudo mv /home/ubuntu/consul-client.json /etc/consul.d/client.json
sudo chown root:consul /etc/consul.d/client.json
sudo chmod 640 /etc/consul.d/client.json
sudo chmod 750 /etc/consul.d

# move Nomad client config
sudo mkdir -p /etc/nomad.d
sudo mv /home/ubuntu/nomad-client.json /etc/nomad.d/client.json
sudo chown root:nomad /etc/nomad.d/client.json
sudo chmod 640 /etc/nomad.d/client.json
sudo chmod 750 /etc/nomad.d

# consul data directory
sudo mkdir -p /opt/consul
sudo chown -R consul:consul /opt/consul
sudo chmod 750 /opt/consul


# nonsul data directory
sudo mkdir -p /opt/nomad
sudo chown -R nomad:nomad /opt/nomad
sudo chmod 750 /opt/nomad

# start consul client
sudo systemctl enable consul
sudo systemctl start consul
#sudo systemctl status consul

# start nomad server
sudo systemctl enable nomad
sudo systemctl start nomad
#sudo systemctl status nomad

# check that the client joined the server
consul members

# verify nomad client joined Nomad server:
nomad node status
