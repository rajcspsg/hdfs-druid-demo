Vagrant.configure("2") do |config|

  config.vm.box = "bento/ubuntu-24.04"
  config.vm.box_version = "202510.26.0"

  # ---------------------------
  # Hadoop VM
  # ---------------------------

  config.vm.define "hadoop" do |hadoop|

    hadoop.vm.hostname = "hadoop"

    hadoop.vm.network "private_network",
      ip: "192.168.56.10"

    hadoop.vm.network "forwarded_port",
      guest: 9870, host: 9870

    hadoop.vm.synced_folder "./data",
      "/vagrant-data"

    hadoop.vm.provider "virtualbox" do |vb|
      vb.name = "hadoop-node"
      vb.memory = 5120
      vb.cpus = 2
    end

    hadoop.vm.provision "shell",
      path: "hadoop/provision.sh"

  end

  # ---------------------------
  # Druid VM
  # ---------------------------

  config.vm.define "druid" do |druid|

    druid.vm.hostname = "druid"

    druid.vm.network "private_network",
      ip: "192.168.56.11"

    druid.vm.network "forwarded_port",
      guest: 8888, host: 8888

    druid.vm.network "forwarded_port",
      guest: 8090, host: 8090

    druid.vm.synced_folder "./druid",
      "/vagrant-druid"

    druid.vm.provider "virtualbox" do |vb|
      vb.name = "druid-node"
      vb.memory = 16384
      vb.cpus = 6
    end

    druid.vm.provision "shell",
      path: "druid/provision.sh"

  end

end
