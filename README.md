# Wisecow on Kubernetes

Containerised deployment of [Wisecow](https://github.com/nyrahul/wisecow), a small web server written in Bash that serves a random quote spoken by a cow. It runs on Minikube, is built and deployed by GitHub Actions, and is served over HTTPS.

## Architecture

Delivery:

```
git push -> GitHub Actions (build) -> Docker Hub -> self-hosted runner (deploy) -> Minikube
```

Traffic:

```
client --HTTPS :4499--> Traefik (TLS ends here) --HTTP--> wisecow Service :4499 --> Pods :4499
```

## Repository layout

| Path | Purpose |
|---|---|
| `wisecow.sh` | Application |
| `Dockerfile` | Container image (Debian slim, non-root user) |
| `k8s/deployment.yaml` | Two replicas with resource limits and a readiness probe |
| `k8s/service.yaml` | ClusterIP Service on port 4499 |
| `k8s/ingress.yaml` | Traefik Ingress with TLS for `wisecow.local` |
| `.github/workflows/ci-cd.yaml` | Build, push and deploy pipeline |

## Prerequisites

- Linux or WSL
- Docker, Minikube, kubectl and Helm
- mkcert and libnss3-tools
- A Docker Hub account

## Setup

If you use your own Docker Hub account, change the image name in `k8s/deployment.yaml`.

1. Start the cluster and deploy the app:

   ```bash
   minikube start
   kubectl apply -f k8s/deployment.yaml -f k8s/service.yaml
   kubectl rollout status deployment/wisecow
   ```

2. Install Traefik:

   ```bash
   helm repo add traefik https://traefik.github.io/charts
   helm repo update
   helm install traefik traefik/traefik -n traefik --create-namespace
   ```

3. Create the certificate and the TLS Secret:

   ```bash
   mkcert -install
   mkcert wisecow.local
   kubectl create secret tls wisecow-tls \
     --cert=wisecow.local.pem --key=wisecow.local-key.pem
   ```

4. Apply the Ingress:

   ```bash
   kubectl apply -f k8s/ingress.yaml
   ```

## Access the application

Forward Traefik's HTTPS port and keep the terminal open:

```bash
kubectl port-forward -n traefik svc/traefik 4499:443
```

In a second terminal:

```bash
curl -v --resolve wisecow.local:4499:127.0.0.1 https://wisecow.local:4499
```

## CI/CD

A push to `main` starts the workflow:

1. **Build:** builds the image, tags it with the commit SHA and pushes it to Docker Hub.
2. **Deploy:** a self-hosted runner updates the Deployment image and waits for the rollout.

It needs:

- Repository secrets `DOCKERHUB_USERNAME` and `DOCKERHUB_TOKEN`
- A self-hosted runner on the machine running Minikube (**Settings > Actions > Runners**)

**Security note:** on a public repository, require approval for workflows from outside contributors and remove the runner when it is no longer needed.

## Notes

- **Service not reachable through `minikube service`:** the Service is `ClusterIP` and has no node port. Access goes through a port-forward.
- **Port 4499:** the container, Service and HTTPS port-forward all use 4499.
- **Local certificate:** mkcert certificates are trusted only on machines that have its local CA. Private keys are not committed.


## Screenshots

### CI/CD workflow
![Workflow](screenshots/workflow.png)

### Docker Hub image
![Docker Hub](screenshots/dockerhub.png)

### Pods and Service
![Pods](screenshots/pods.png)

### Ingress
![Ingress](screenshots/ingress.png)

### HTTPS on port 4499
![HTTPS](screenshots/https.png)


