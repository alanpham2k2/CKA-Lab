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
  name: management-frontend
  namespace: default
spec:
  replicas: 5
  selector:
    matchLabels:
      app: management-frontend
  strategy:
    rollingUpdate:
      maxSurge: 25%
      maxUnavailable: 25%
    type: RollingUpdate
  template:
    metadata:
      labels:
        app: management-frontend
    spec:
      containers:
      - image: nginx:alpine
        imagePullPolicy: IfNotPresent
        name: nginx
        resources: {}
        terminationMessagePath: /dev/termination-log
        terminationMessagePolicy: File
      dnsPolicy: ClusterFirst
      nodeName: staging-node1
      restartPolicy: Always
      schedulerName: default-scheduler
      securityContext: {}
      terminationGracePeriodSeconds: 30
YAML

cat <<'NOTE' > /root/note.md
If `kubectl get pods` constantly shows a pod in `Pending`, it means the API Server accepted the Pod manifest and stored it in etcd, but NO Node has been assigned to run it yet

The Kubernetes Scheduler continuously watches for Pods whose `.spec.nodeName` is EMPTY
- If `.spec.nodeName` is empty → the Scheduler tries to find a suitable Node → If no node satisfies the scheduling requirements (e.g., insufficient resources, taints, node selectors, affinities), the Pod stays in `Pending` and the Scheduler emits a `FailedScheduling event`
- If `.spec.nodeName` is MANUALLY SET in your YAML → the Scheduler completely SKIPS scheduling for this Pod because it assumes you want to schedule it yourself (static/manual binding) → `nodeName` does NOT exist or whose Kubelet is NOT running, the Pod will stay in `Pending` forever

When you run kubectl logs, kubectl never talks directly to the container. It sends the request to the API Server, which then proxies the request to the Kubelet on the Node where the Pod is running. If the Node does not exist, is down, or is unreachable, the API Server cannot contact that Kubelet, so the logs request fails — usually with "Not Found", "Error from server", or a connection error.
NOTE

cat <<'SOLUTION' > /root/solution.md
`kubectl get deployment -o wide`
`kubectl get pod -l app=management-frontend -o wide`
`kubectl describe pod management-frontend-789ffcd994-2nvmq`
`kubectl logs management-frontend-789ffcd994-2nvmq`
`kubectl get nodes`
`kubectl edit deployment management-frontend`
SOLUTION
EOF


echo "✅ Problem related to Deployment"
echo "💡 See note.md and solution.md for explanation"
