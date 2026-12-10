import java.security.MessageDigest

def shortHash(String input) {
    def digest = MessageDigest.getInstance("SHA-256").digest(input.getBytes("UTF-8"))
    return digest.encodeHex().toString().take(8)
}

pipeline {
    agent any

    environment {
        GIT_REPO_URL   = "https://github.com/wgnferhatkarakoc/java-hello-world.git"
        GIT_BRANCH     = "main"
        NEXUS_REGISTRY = "192.168.76.128:8082"
        IMAGE_NAME     = "java-hello-world"
        NEXUS_CREDS_ID = "nexus-creds"
        SONAR_PROJECT  = "java-hello-world"
        TRIVY_SEVERITY = "HIGH,CRITICAL"
    }

    stages {
        stage('Checkout') {
            steps {
                git branch: "${GIT_BRANCH}", url: "${GIT_REPO_URL}"
            }
        }

        stage('Generate Short Image Tag') {
            steps {
                script {
                    def commitPart = env.GIT_COMMIT ? env.GIT_COMMIT.take(6) : "nogit"
                    def seed = "${env.JOB_NAME}-${env.BUILD_NUMBER}-${commitPart}-${System.currentTimeMillis()}"
                    env.IMAGE_TAG = shortHash(seed)
                    env.FULL_IMAGE = "${NEXUS_REGISTRY}/${IMAGE_NAME}:${env.IMAGE_TAG}"
                    echo "Kisa imaj tag'i: ${env.IMAGE_TAG}"
                    echo "Push edilecek imaj: ${env.FULL_IMAGE}"
                }
            }
        }

        stage('SonarQube Analysis') {
            steps {
                withSonarQubeEnv('sonarqube') {
                    sh """
                        docker run --rm \
                          --network cicd-net \
                          -v "${WORKSPACE}:/usr/src" \
                          -w /usr/src \
                          sonarsource/sonar-scanner-cli \
                          -Dsonar.projectKey=${SONAR_PROJECT} \
                          -Dsonar.projectName=${SONAR_PROJECT} \
                          -Dsonar.sources=src/main \
                          -Dsonar.java.binaries=target/classes \
                          -Dsonar.host.url=http://sonarqube:9000 \
                          -Dsonar.token=\${SONAR_TOKEN}
                    """
                }
            }
        }

        stage('Docker Build (No Cache)') {
            steps {
                script {
                    docker.build(env.FULL_IMAGE, "--no-cache --pull .")
                }
            }
        }

        stage('Trivy Security Scan') {
            steps {
                sh """
                    docker run --rm \
                      --network cicd-net \
                      -v /var/run/docker.sock:/var/run/docker.sock \
                      aquasec/trivy:latest image \
                      --severity ${TRIVY_SEVERITY} \
                      --exit-code 1 \
                      ${env.FULL_IMAGE}
                """
            }
        }

        stage('Push to Nexus') {
            steps {
                script {
                    docker.withRegistry("http://${NEXUS_REGISTRY}", NEXUS_CREDS_ID) {
                        docker.image(env.FULL_IMAGE).push()
                    }
                }
            }
        }
    }

    post {
        always {
            sh "docker rmi ${env.FULL_IMAGE} || true"
        }
    }
}
