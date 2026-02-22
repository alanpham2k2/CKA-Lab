#!/bin/bash

# 1. Recreate cluster
echo "Creating kind cluster..."
kind delete cluster --name test >/dev/null 2>&1
# Note: Ensure you have your cluster-config.yaml in the same directory, or remove the config flag if unneeded
kind create cluster --name test --config cluster-config.yaml

CONTROL_PLANE=test-control-plane

# Wait for the node to be fully ready before proceeding
echo "Waiting for control plane to be ready..."
kubectl wait --for=condition=Ready node/$CONTROL_PLANE --timeout=90s

# 2. Break the controller manager FIRST
echo "Injecting the failure into the control plane..."
docker exec -i "$CONTROL_PLANE" bash <<'EOF'
apt-get update >/dev/null 2>&1 && apt-get install vim -y >/dev/null 2>&1

sed -i 's/- kube-controller-manager/- kube-controller-manegaar/' /etc/kubernetes/manifests/kube-controller-manager.yaml
EOF

# Give the kubelet a few seconds to apply the broken manifest and kill the controller
sleep 5

# 3. Create the deployment AFTER the controller is broken
# The API server accepts this, but no controller exists to create the ReplicaSet
echo "Creating video-app deployment..."
kubectl create deployment video-app --image=redis:7.2.1 --replicas=2

# 4. Create the solution file inside the node
docker exec -i "$CONTROL_PLANE" bash <<'EOF'
cat <<'SOLUTION' > /root/solution.md
`kubectl describe deployment video-app`
`kubectl get rs -l app=video-app`
`kubectl get pods -n kube-system | grep kube-controller-manager`
`kubectl describe pod -n kube-system <insert-pod-name-here>`
`vi /etc/kubernetes/manifests/kube-controller-manager.yaml`
`kubectl get rs -l app=video-app`
`kubectl get deployments.apps video-app`
SOLUTION

cat <<'NOTE' > /root/note.md
API Server accepts your Deployment & saves it to etcd. Deployment Controller notices a new Deployment was created. Its only job is to create and manage a ReplicaSet. Once it does this, it logs an Event on the Deployment saying, "Scaled up replica set...". ReplicaSet Controller notices a new ReplicaSet was created. Its job is to create the actual Pods.
NOTE
EOF

echo ""
echo "video-app deployment replicas 0. fix this issue, expected: 2 replicas"
echo "💡 See /root/solution.md inside the node for the answer key."
