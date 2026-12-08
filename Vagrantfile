# Workaround: on recent macOS, Vagrant's default port probe
# (Socket.tcp with connect_timeout) misreports every port as "in use",
# causing bogus "port collision" errors. Use a plain TCPSocket probe instead.
require "socket"
require "timeout"
require "vagrant/util/is_port_open"
Vagrant::Util::IsPortOpen.module_eval do
  def is_port_open?(host, port)
    Timeout.timeout(1) { TCPSocket.new(host, port).close }
    true
  rescue Errno::ECONNREFUSED, Errno::ETIMEDOUT, Errno::EHOSTUNREACH,
         Errno::ENETUNREACH, Errno::EACCES, Errno::ENOTCONN,
         Errno::EALREADY, Errno::EINVAL, Timeout::Error
    false
  end
end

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
      guest: 9870, host: 9870,
      auto_correct: true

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
      guest: 8888, host: 8888,
      auto_correct: true

    druid.vm.network "forwarded_port",
      guest: 8090, host: 8090,
      auto_correct: true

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
