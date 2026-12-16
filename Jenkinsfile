
pipeline {
    agent any

    tools {
        nodejs "node"
    }

    stages {

        stage('Increment Version') {
            steps {
                script {
                    dir("app") {
                        sh "npm version minor --no-git-tag-version"

                        def packageJson = readJSON file: 'package.json'
                        def version = packageJson.version

                        env.IMAGE_NAME = "${version}-${BUILD_NUMBER}"

                        echo "New application version: ${version}"
                        echo "Docker image tag: ${env.IMAGE_NAME}"
                    }
                }
            }
        }

        stage('Run Tests') {
            steps {
                script {
                    dir("app") {
                        sh "npm install"
                        sh "npm run test"
                    }
                }
            }
        }

        stage('Build and Push Docker Image') {
            steps {
                withCredentials([
                    usernamePassword(
                        credentialsId: 'docker-credentials',
                        usernameVariable: 'USER',
                        passwordVariable: 'PASS'
                    )
                ]) {
                    sh "docker build -t nsairun/myapp:${IMAGE_NAME} ."

                    sh 'echo "$PASS" | docker login -u "$USER" --password-stdin'

                    sh "docker push nsairun/myapp:${IMAGE_NAME}"
                }
            }
        }

        stage('Deploy to EC2') {
            steps {
                script {
                    def ec2Instance = "ubuntu@13.53.175.11"

                    sshagent(['aws-ec2-ssh']) {

                        sh """
                            scp -o StrictHostKeyChecking=no \
                            server-cmds.sh \
                            ${ec2Instance}:/home/ubuntu/
                        """

                        sh """
                            scp -o StrictHostKeyChecking=no \
                            docker-compose.yml \
                            ${ec2Instance}:/home/ubuntu/
                        """

                        sh """
                            ssh -o StrictHostKeyChecking=no \
                            ${ec2Instance} \
                            'bash /home/ubuntu/server-cmds.sh ${IMAGE_NAME}'
                        """
                    }
                }
            }
        }

        stage('Commit Version Update') {
            steps {
                script {
                    withCredentials([
                        gitUsernamePassword(
                            credentialsId: 'github-credentials',
                            gitToolName: 'Git'
                        )
                    ]) {
                        sh '''
                          git config user.email "jenkins@example.com"
                          git config user.name "jenkins"

                          git add app/package.json

                          git commit -m "ci: version bump" || echo "No changes to commit"

                          echo "Pushing version update to branch: ${BRANCH_NAME}"

                          git push origin HEAD:${BRANCH_NAME}
                        '''
                    }
                }
            }
        }
    }
}
