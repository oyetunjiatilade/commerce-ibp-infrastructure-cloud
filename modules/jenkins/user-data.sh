#!/bin/bash

set -eux

apt-get update -y

# Install Docker
apt-get install -y docker.io docker-compose nginx awscli curl unzip

systemctl enable docker
systemctl start docker



# Add Oyetunji
useradd -m -d /home/oyetunji -s /bin/bash -G 33 oyetunji
mkdir /home/oyetunji/.ssh
chown oyetunji:oyetunji /home/oyetunji/.ssh
echo "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAABgQCgq0pknp827UfPGa7QZ3eBASidwoEjdbK2Jq8ed4XSsCzpDWwz0le778ZBm2b0x2dYMD3hHN9CG2enE/0C8ziuHpvlO0mKwjodzzrGAfU+ovOSA259oeRiu4ybt2lN9zMu0qEin7kbxwLrkEYuZ+lSWWupaDkaTYRC8592gdJclr8wa3nKg0B6ekWyMPY1t7NiPscW+/PSkX/rC78dc5SQ2um5hvBsHnrtubMPOEO7d2cL4abDfWj+eSutsvpCXhtW8iXhQmOETiqrWersmJi5/iwHlnQN26Luoss/kR74uIzvRGHiAX1R/JgsDxat+bI7+rgq42wAlqqeAT/m1LrzxXsUjOwqtYYLWE7W22UPkMZPXZUe6bwTS3sSMAgktRrveNwOSX+2MdAV2j3T4x44MVhArp47e5P19vRpoXqOsf1+E59uiRshElc5tRzGQ8cvoGe4FJTR6TS4Zl3ecaKdRxwF3WnalUt5e5VCBln3PlnABe8YB8lnorK+Df7OxYM= HP@DESKTOP-7O7NKOG" > /home/oyetunji/.ssh/authorized_keys
chown oyetunji:oyetunji /home/oyetunji/.ssh/authorized_keys
chmod 600 /home/oyetunji/.ssh/authorized_keys
echo 'oyetunji ALL=(ALL) NOPASSWD:ALL' >> /etc/sudoers


usermod -aG docker ubuntu
usermod -a -G oyetunji ubuntu
usermod -a -G ubuntu oyetunji
usermod -a -G docker oyetunji

newgrp docker

aws s3 cp s3://mcultivo-configuration/jenkins-nginx /etc/nginx/sites-available/jenkins.mcultivo.com

mkdir /etc/nginx/ssl
aws s3 cp s3://mcultivo-configuration/fullchain.pem /etc/nginx/ssl/fullchain.pem
aws s3 cp s3://mcultivo-configuration/STAR.mcultivo.com_key.txt /etc/nginx/ssl/STAR.mcultivo.com_key.txt

ln -s /etc/nginx/sites-available/jenkins.mcultivo.com /etc/nginx/sites-enabled/

unlink /etc/nginx/sites-enabled/default

#Remove Apache
systemctl stop apache2 || true
systemctl disable apache2 || true

systemctl enable nginx
systemctl start nginx

# Create Jenkins volume
docker volume create jenkins_home

# Run Jenkins container
docker run -d \
--name jenkins \
--restart unless-stopped \
-p 8080:8080 \
-p 50000:50000 \
-v jenkins_home:/var/jenkins_home \
-v /var/run/docker.sock:/var/run/docker.sock \
jenkins/jenkins:lts

docker ps
