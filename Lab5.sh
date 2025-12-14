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
  name: space1
  labels:
    name: space1
---
apiVersion: v1
kind: Namespace
metadata:
  name: space2
  labels:
    name: space2
YAML

sleep 5

cat <<YAML | kubectl apply -f - >/dev/null
apiVersion: v1
kind: Pod
metadata:
  name: app1-0
  namespace: space1
  labels:
    app: app1    
spec:
  containers:
  - image: nginx:1.21.5-alpine
    name: c
---
apiVersion: v1
kind: Pod
metadata:
  name: microservice1-0
  namespace: space2
  labels:
    app: microservice1
spec:
  containers:
  - image: nginx:1.21.5-alpine
    name: c
---
apiVersion: v1
kind: Pod
metadata:
  name: microservice2-0
  namespace: space2
  labels:
    app: microservice2
spec:
  containers:
  - image: nginx:1.21.5-alpine
    name: c
YAML

cat <<'NOTE' > /root/note.md
`spec.podSelector`:
- For **Ingress** rules, these pods are the **Destination** (traffic comes _to_ them)
- For **Egress** rules, these pods are the **Source** (traffic leaves _from_ them)

`ingress.from.podSelector`: Define **who is allowed to enter**
`egress.to.podSelector`: Define **where traffic is allowed to go**

NetworkPolicy is stateful 
NOTE

cat <<'SOLUTION' > /root/solution.md
kubectl get namespace --show-labels

apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: np
  namespace: space1
spec:
  podSelector: {}          # Selects ALL pods in space1
  policyTypes:
  - Egress                 # Only restricting outgoing traffic
  egress:
  - to:
    - namespaceSelector:   # Allow traffic to namespace with this label
        matchLabels:
          name: space2
  - ports:                 # Allow DNS (required for service discovery)
    - protocol: TCP
      port: 53
    - protocol: UDP
      port: 53

apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: np
  namespace: space2
spec:
  podSelector: {}          # Selects ALL pods in space2
  policyTypes:
  - Ingress                # Only restricting incoming traffic
  ingress:
  - from:
    - namespaceSelector:   # Allow traffic FROM namespace with this label
        matchLabels:
          name: space1
SOLUTION
EOF


echo "There are existing Pods in Namespace space1 and space2"
echo "We need a new NetworkPolicy named np that restricts all Pods in Namespace space1 to only have outgoing traffic to Pods in Namespace space2. Incoming traffic not affected."
echo "We also need a new NetworkPolicy named np that restricts all Pods in Namespace space2 to only have incoming traffic from Pods in Namespace space1. Outgoing traffic not affected."
echo "The NetworkPolicies should still allow outgoing DNS traffic on port 53 TCP and UDP."
echo "💡 See note.md and solution.md for explanation"
