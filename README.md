# AWS Final Project — Automated CI/CD Deployment

A hands-on AWS and DevOps Bootcamp project that provisions cloud infrastructure and deploys a Node.js application through a Jenkins Multibranch CI/CD pipeline.

The project brings together **AWS, AWS CLI, IAM, VPC, EC2, Linux, SSH, Docker, Docker Compose, Jenkins, Git, GitHub, and Docker Hub**.

## Project goals

- Provision AWS infrastructure from the command line rather than relying entirely on the AWS Console.
- Configure an IAM identity and AWS CLI access for infrastructure management.
- Build and test a Node.js application through Jenkins.
- Build and publish versioned Docker images.
- Deploy the application to an EC2 instance using SSH and Docker Compose.
- Run the workflow independently for Git branches such as `main` and `develop`.
- Automatically update the application version in the branch being built.

## Architecture and workflow

```text
Developer pushes to GitHub
          |
          v
Jenkins Multibranch Pipeline
          |
          +--> Discover/build the changed branch
          |
          +--> Increment app version
          |
          +--> Install dependencies and run tests
          |
          +--> Build Docker image
          |
          +--> Push versioned image to Docker Hub
          |
          +--> SSH/SCP to AWS EC2
          |       |
          |       +--> Copy deployment script and Compose file
          |       +--> Pull the image
          |       +--> Start/update the application
          |
          +--> Commit version update to the same Git branch
```

## AWS infrastructure

The AWS environment was prepared using the AWS CLI.

- Created a dedicated IAM user for the project and configured CLI credentials.
- Created a custom VPC using the AWS CLI.
- Provisioned an EC2 instance using the AWS CLI.
- Connected to the instance over SSH.
- Installed Docker Engine and the Docker Compose plugin on the EC2 host.
- Configured the EC2 security group to allow application access through HTTP and administrative SSH access from an approved source.

**Security note:** Keep IAM access keys, SSH private keys, passwords, and personal access tokens out of this repository. Restrict SSH (TCP 22) to trusted source IP addresses. Allow HTTP (TCP 80) only when the application needs to be publicly accessible.

## Application and containers

The application is a Node.js/Express web app listening on port **3000** inside the container.

The root-level `Dockerfile`:

1. Uses `node:24-alpine` as its base image.
2. Sets `/usr/src/app` as the working directory.
3. Copies the application package files and installs dependencies.
4. Copies the application source.
5. Exposes port 3000 and starts the app with `node server.js`.

The `docker-compose.yml` file runs the published image as the `aws-exercises` container, maps host port **80** to container port **3000**, and uses the `unless-stopped` restart policy.

The Compose file reads the image name from the `IMAGE` environment variable. The deployment script sets this variable to the versioned Docker Hub image before running Compose.

## Jenkins CI/CD pipeline

The pipeline is defined in the root-level `Jenkinsfile` and uses a Jenkins Multibranch Pipeline so each discovered Git branch can be built independently.

### Pipeline stages

| Stage | What it does |
|---|---|
| Increment Version | Runs `npm version minor --no-git-tag-version` in `app/`, reads the updated package version, and creates an image tag using the version and Jenkins build number. |
| Run Tests | Installs Node.js dependencies and runs `npm run test`. |
| Build and Push Docker Image | Builds `nsairun/myapp:<version>-<build-number>`, authenticates to Docker Hub using Jenkins credentials, and pushes the image. |
| Deploy to EC2 | Uses SSH/SCP to transfer `server-cmds.sh` and `docker-compose.yml` to EC2, then runs the deployment script remotely. |
| Commit Version Update | Commits the updated `app/package.json` and pushes the commit to the branch currently being built using Jenkins' `BRANCH_NAME` variable. |

### Jenkins configuration

Configure the following tools, plugins, and credentials in Jenkins before running the pipeline:

- **NodeJS tool:** configured with the name `node` (as referenced in the Jenkinsfile).
- **Pipeline Utility Steps:** provides the `readJSON` step.
- **SSH Agent plugin:** provides the `sshagent` step.
- **Git plugin / Git client:** used for source checkout and pushing version updates.
- **Docker access:** the Jenkins build agent must be able to run Docker commands.
- **Docker Hub credential:** username/password credential with ID `docker-credentials`.
- **AWS SSH credential:** SSH private-key credential with ID `aws-ec2-ssh`, for the EC2 `ubuntu` user.
- **GitHub credential:** username/password credential with ID `github-credentials`, using a GitHub token as the password. The token needs repository contents write access for the target repository.

The Jenkinsfile currently contains the EC2 SSH destination. Update that destination if the instance's public address changes. For a more maintainable setup, move the host and image repository into Jenkins environment variables or credentials rather than hardcoding them.

A Multibranch Pipeline job should point to this repository and use `Jenkinsfile` as its script path. Configure branch discovery and an SCM webhook or polling trigger so changes are detected automatically.

## Repository structure

```text
.
├── Jenkinsfile
├── Dockerfile
├── docker-compose.yml
├── server-cmds.sh
└── app/
    ├── images/
    ├── index.html
    ├── package.json
    ├── package-lock.json
    ├── server.js
    └── server.test.js
```

## Running the application locally

Requirements: Node.js and npm.

```bash
cd app
npm install
npm test
npm start
```

The application listens on port 3000. Open `http://localhost:3000` in a browser.

To build the container image from the repository root:

```bash
docker build -t nsairun/myapp:local .
docker run --rm -p 3000:3000 nsairun/myapp:local
```

Then open `http://localhost:3000`.

## Deployment files

- **`docker-compose.yml`** — defines the application container, image variable, port mapping, and restart policy.
- **`server-cmds.sh`** — validates the image tag, sets the image reference, pulls the image, and runs `docker compose up -d` on EC2.
- **`Jenkinsfile`** — automates versioning, tests, image publishing, deployment, and the version-update commit.

The EC2 host needs Docker and Docker Compose installed, and the instance security group must permit the required inbound traffic. The EC2 instance must also be able to reach Docker Hub to pull the image.

## Troubleshooting notes

Issues encountered and investigated during this exercise included:

- **npm `EIDLETIMEOUT`:** dependency installation timed out while connecting to the npm registry during a Docker build. Check network connectivity and retry the build; consider configuring npm retry and timeout options for unreliable networks.
- **Git non-fast-forward rejection:** a push was rejected because the remote branch had advanced. The Multibranch Pipeline also initially pushed every version update to `main`. The push target was corrected to `HEAD:${BRANCH_NAME}` so the current branch is targeted. If the remote branch advances again, synchronize carefully; do not force-push over remote work.
- **SSH connection reset:** Jenkins could not transfer deployment files to EC2 because the SSH connection was being reset. The EC2 security group's SSH inbound rule was reviewed and updated for the trusted client IP. The correct SSH username and private-key path were also verified.
- **Browser access:** confirm the EC2 security group allows inbound TCP port 80 and that the application container is running and listening on port 3000 internally.

## Project status

The `main` and `develop` Multibranch Pipeline builds completed successfully, including Docker image publishing and deployment to EC2.

## What I learned

This project provided practical experience connecting cloud infrastructure provisioning, IAM, VPC networking, EC2 administration, containerization, source control, Jenkins automation, and remote deployment. It also reinforced that a working CI/CD pipeline depends on correct networking, credentials, permissions, and infrastructure configuration—not just pipeline syntax.

---

**Author:** [Ntumnyuy Emmanuel](https://github.com/Ntumnyuy-AWS)

**Repository:** https://github.com/Ntumnyuy-AWS/Aws-final-project
