#!/bin/bash

# Recreate cluster
kind delete cluster --name test >/dev/null 2>&1
kind create cluster --name test --config cluster-config.yaml


CONTROL_PLANE=test-control-plane

# Execute commands INSIDE the control plane node
docker exec -i "$CONTROL_PLANE" bash <<'EOF'
apt-get update >/dev/null 2>&1 && apt-get install vim -y >/dev/null 2>&1

kubectl create configmap app-config --from-literal=region=us-east >/dev/null

cat <<YAML | kubectl apply -f - >/dev/null
apiVersion: apps/v1
kind: Deployment
metadata:
  name: api
spec:
  replicas: 3
  selector:
    matchLabels:
      app: api
  template:
    metadata:
      labels:
        app: api
    spec:
      containers:
      - name: httpd
        image: httpd:2.4.52-alpine
      - name: sidecar
        image: busybox
        command: ["sh", "-c", "sleep 3600"]
        env:
        - name: CATEGORY
          valueFrom:
            configMapKeyRef:
              name: app-config
              key: category
YAML

cat <<'NOTE' > /root/note.md
If a container is stuck in a **pre-start phase** — such as `ImagePullBackOff`, `CreateContainerConfigError`, `ErrImagePull`, or `CrashLoopBackOff` **(before the first successful start)** — then `kubectl logs` will fail because there is **no running container process yet**.

Since no process has started, there are **no stdout/stderr log files** for the kubelet to stream.

`kubectl logs` only works when the container has **either started at least once** (running or exited), because only then does the container runtime have log output to retrieve.
NOTE

cat <<'SOLUTION' > /root/solution.md
`kubectl get deployment -o wide`
`kubectl get pod -l app=api`
`kubectl describe pod api-868855d6c4-5kdqj`
`kubectl logs api-868855d6c4-5kdqj -c sidecar`
`kubectl describe pod api-868855d6c4-5kdqj`
`kubectl describe configmap app-config`
`kubectl edit deployment api`
SOLUTION
EOF


echo "✅ Problem related to Deployment"
echo "💡 See note.md and solution.md for explanation"
