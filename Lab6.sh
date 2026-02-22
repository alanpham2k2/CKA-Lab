#!/bin/bash

# Recreate cluster
kind delete cluster --name test >/dev/null 2>&1
kind create cluster --name test --config cluster-config.yaml


CONTROL_PLANE=test-control-plane

# Execute commands INSIDE the control plane node
docker exec -i "$CONTROL_PLANE" bash <<'EOF'
apt-get update >/dev/null 2>&1 && apt-get install vim -y >/dev/null 2>&1

cat <<YAML | kubectl apply -f - >/dev/null
apiVersion: v1
kind: Namespace
metadata:
  name: level-1000
---
apiVersion: v1
kind: Namespace
metadata:
  name: level-1001
---
apiVersion: v1
kind: Namespace
metadata:
  name: level-1002
---
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: np-100x
  namespace: default
spec:
  podSelector:
    matchLabels:
      level: 100x
  policyTypes:
  - Egress
  egress:
  - to:
    - namespaceSelector:
        matchLabels:
          kubernetes.io/metadata.name: level-1000
      podSelector:
        matchLabels:
          level: 100x
  - to:
    - namespaceSelector:
        matchLabels:
          kubernetes.io/metadata.name: level-1000
      podSelector:
        matchLabels:
          level: 100x
  - to:
    - namespaceSelector:
        matchLabels:
          kubernetes.io/metadata.name: level-1002
      podSelector:
        matchLabels:
          level: 100x
  - ports:
    - port: 53
      protocol: TCP
    - port: 53
      protocol: UDP
---
apiVersion: v1
kind: Pod
metadata:
  labels:
    level: 100x
  name: tester-0
  namespace: default
spec:
  containers:
  - image: nginx:alpine
    name: nginx
---
apiVersion: v1
kind: Pod
metadata:
  labels:
    level: 100x
  name: tester-0
  namespace: level-1000
spec:
  containers:
  - image: nginx:alpine
    name: nginx
---
apiVersion: v1
kind: Pod
metadata:
  labels:
    level: 100x
  name: tester-0
  namespace: level-1001
spec:
  containers:
  - image: nginx:alpine
    name: nginx
---
apiVersion: v1
kind: Pod
metadata:
  labels:
    level: 100x
  name: tester-0
  namespace: level-1002
spec:
  containers:
  - image: nginx:alpine
    name: nginx
YAML

cat <<'SOLUTION' > /root/solution.md
kubectl get pods -n default -l level=100x
kubectl get pods -n level-1001 -l level=100x -o wide 
kubectl exec -it tester-0 -n default -- wget --spider --timeout=2 192.168.0.8 # do similar for other pods
kubectl edit networkpolicy np-100x -n default
SOLUTION
EOF


echo "All  Pods  in  Namespace  default with label  level=100x should be able to communicate with  Pods  with label  level=100x in  Namespaces level-1000, level-1001 and level-1002."
echo "Fix the existing NetworkPolicy np-100x to ensure this."
echo "💡 See note.md and solution.md for explanation"
