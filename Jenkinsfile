pipeline {
    agent any

    environment {
        GIT_REPO_URL   = "https://github.com/wgnferhatkarakoc/java-hello-world.git"
        GIT_BRANCH     = "main"
        NEXUS_REGISTRY = "192.168.76.128:8082"
        IMAGE_NAME     = "java-hello-world"
        NEXUS_CREDS_ID = "nexus-creds"
        SONAR_HOST_URL = "http://192.168.76.128:9000"
        SONAR_TOKEN_ID = "sonar-token"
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
                    def shortHash = sh(
                        script: """
                            COMMIT_SHORT=\$(git rev-parse --short=6 HEAD 2>/dev/null || echo "nogit")
                            SEED="${JOB_NAME}-${BUILD_NUMBER}-\${COMMIT_SHORT}-\$(date +%s%N)"
                            printf "%s" "\$SEED" | sha256sum | cut -c1-8
                        """,
                        returnStdout: true
                    ).trim()

                    env.IMAGE_TAG = shortHash
                    env.FULL_IMAGE = "${NEXUS_REGISTRY}/${IMAGE_NAME}:${env.IMAGE_TAG}"
                    echo "Kisa imaj tag'i: ${env.IMAGE_TAG}"
                    echo "Push edilecek imaj: ${env.FULL_IMAGE}"
                }
            }
        }

        stage('SonarQube Analysis') {
            steps {
                withCredentials([string(credentialsId: "${SONAR_TOKEN_ID}", variable: 'SONAR_TOKEN')]) {
                    sh """
                        pwd
                        ls -la
                        if [ -d "src/main/java/com/example/demo" ]; then
                            SOURCES_PATH="src/main/java/com/example/demo"
                        elif [ -d "src/main/java" ]; then
                            SOURCES_PATH="src/main/java"
                        elif [ -d "src" ]; then
                            SOURCES_PATH="src"
                        else
                            SOURCES_PATH="."
                        fi

                        echo "Kullanilan sonar.sources: \${SOURCES_PATH}"

                        docker run --rm \
                          -v "${WORKSPACE}:/usr/src" \
                          -w /usr/src \
                          sonarsource/sonar-scanner-cli \
                          -Dsonar.projectKey=${SONAR_PROJECT} \
                          -Dsonar.projectName=${SONAR_PROJECT} \
                          -Dsonar.sources=\${SOURCES_PATH} \
                          -Dsonar.host.url=${SONAR_HOST_URL} \
                          -Dsonar.login=\${SONAR_TOKEN}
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
            sh """
                if [ -n "${FULL_IMAGE}" ]; then
                    docker rmi "${FULL_IMAGE}" || true
                fi
            """
        }
    }
}
