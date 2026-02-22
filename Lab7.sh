#!/bin/bash

# Recreate cluster
kind delete cluster --name test >/dev/null 2>&1
kind create cluster --name test --config cluster-config.yaml


CONTROL_PLANE=test-control-plane

# Execute commands INSIDE the control plane node
docker exec -i "$CONTROL_PLANE" bash <<'EOF'
apt-get update >/dev/null 2>&1 && apt-get install vim -y >/dev/null 2>&1

cat <<'NOTE' > /root/note.md
- K8s includes built-in **ClusterRoles** to simplify RBAC. The `view` role provides standard read-only access. It sits at the bottom of the default hierarchy: `view` < `edit` < `admin` < `cluster-admin`
- `view` **CANNOT** view contents of `Secret`, `Roles`, `RoleBindings`, `ClusterRoles`, `ClusterRoleBindings` 
- A `RoleBinding` can only reference a `Role` that exists in the **same namespace** as the binding itself.
NOTE

cat <<'SOLUTION' > /root/solution.md
kubectl -n ns1 create serviceaccount pipeline 
kubectl -n ns2 create serviceaccount pipeline 

kubectl create clusterrolebinding pipeline-view-global \
  --clusterrole=view \
  --serviceaccount=ns1:pipeline \
  --serviceaccount=ns2:pipeline

kubectl create clusterrole deployment-manager \
  --verb create,delete \
  --resource deployments

kubectl -n ns1 create rolebinding pipeline-deployment-manager \
  --clusterrole=deployment-manager \
  --serviceaccount=ns1:pipeline
# Similar for ns2

kubectl auth can-i list nodes --as=system:serviceaccount:ns1:pipeline
kubectl auth can-i create deployments -n ns1 --as=system:serviceaccount:ns1:pipeline
kubectl auth can-i create deployments -n ns2 --as=system:serviceaccount:ns1:pipeline
kubectl auth can-i delete pods -n ns1 --as=system:serviceaccount:ns1:pipeline
SOLUTION
EOF

echo "Create Namespaces ns1 and ns2."
echo "Create ServiceAccount pipeline in both Namespaces."
echo "These SAs should be allowed to view almost everything in the whole cluster."
echo "These SAs should also be allowed to create and delete Deployments in their Namespace."
echo "Verify everything (2 yes, 2 no)"
echo "💡 See note.md and solution.md for explanation"
