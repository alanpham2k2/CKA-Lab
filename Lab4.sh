#!/bin/bash

# Recreate cluster
kind delete cluster --name test >/dev/null 2>&1
kind create cluster --name test --config cluster-config.yaml


CONTROL_PLANE=test-control-plane

# Execute commands INSIDE the control plane node
docker exec -i "$CONTROL_PLANE" bash <<'EOF'
apt-get update >/dev/null 2>&1 && apt-get install vim -y >/dev/null 2>&1

cat <<YAML | kubectl apply -f - >/dev/null
apiVersion: apps/v1
kind: Deployment
metadata:
  annotations:
    deployment.kubernetes.io/revision: "1"
  name: collect-data
spec:
  replicas: 2
  selector:
    matchLabels:
      app: collect-data
  template:
    metadata:
      labels:
        app: collect-data
    spec:
      containers:
      - image: nginx:1.21.6-alpine
        imagePullPolicy: IfNotPresent
        name: nginx
      - image: httpd:2.4.52-alpine
        imagePullPolicy: IfNotPresent
        name: httpd
YAML

cat <<'NOTE' > /root/note.md
Containers in the same Pod share the same Network Namespace 👉 By default, standard Nginx and Apache images both try to bind to Port 80 👉 Two processes cannot listen on the same TCP port (80) on the same interface at the same time. The first one to start wins; the second one crashes with an "Address already in use" error

When you see Ready: 1/2 combined with CrashLoopBackOff, your immediate mental model should be: "This is a Multi-Container Pod (Sidecar) issue."
NOTE

cat <<'SOLUTION' > /root/solution.md
kubectl get pods
kubectl describe pod collect-data-59dbb59b6d-5jjxj
kubectl logs collect-data-59dbb59b6d-5jjxj --all-containers=true > /root/logs.log
cat /root/logs.log
SOLUTION
EOF


echo "✅ Problem related to Deployment"
echo "Write the logs of ALL containers to /root/logs.log"
echo "💡 See note.md and solution.md for explanation"
