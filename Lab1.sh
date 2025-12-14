#!/bin/bash

# Recreate cluster
kind delete cluster --name test >/dev/null 2>&1
kind create cluster --name test --config cluster-config.yaml

CONTROL_PLANE=test-control-plane

# Execute commands INSIDE the control plane node
docker exec -i "$CONTROL_PLANE" bash <<'EOF'
apt-get update >/dev/null 2>&1 && apt-get install vim -y >/dev/null 2>&1

sed -i 's/metadata:/metadata;/' /etc/kubernetes/manifests/kube-apiserver.yaml
sed -i 's/authorization-mode/authorization-modus/' /etc/kubernetes/manifests/kube-apiserver.yaml
sed -i 's/2379/23000/g' /etc/kubernetes/manifests/kube-apiserver.yaml

cat <<'NOTE' > /root/solution.md
`kubectl get nodes`
`crictl ps | grep apiserver`
`journalctl -u kubelet | grep "kube-apiserver.yaml" | tail -n 20`
`vi /etc/kubernetes/manifests/kube-apiserver.yaml`
`crictl ps -a | grep apiserver`
`crictl logs 1d659f689509b `
`vi /etc/kubernetes/manifests/kube-apiserver.yaml`
`crictl ps -a | grep apiserver`
`crictl logs 7ef5a263c61cb`
`cat /etc/kubernetes/manifests/etcd.yaml | grep -C 2 advertise-client`
`vi /etc/kubernetes/manifests/kube-apiserver.yaml`
`crictl ps | grep apiserver`
`kubectl get nodes`
NOTE
EOF

echo "✅ Problem related to API Server"
echo "💡 See solution.md for explanation"
