def notifyTelegram(String channel, String reference, String chatId) {
    def message = """flon-core ${channel}: ${currentBuild.currentResult}
Ref: ${reference ?: 'unspecified'}
Build: ${env.JOB_NAME} #${env.BUILD_NUMBER}"""

    catchError(buildResult: 'SUCCESS', stageResult: 'SUCCESS',
               message: 'Telegram notification failed') {
        // Queue cancellation can reach post actions before the build agent has a workspace.
        timeout(time: 1, unit: 'MINUTES') {
            node('master') {
                withCredentials([string(credentialsId: 'tgbot', variable: 'TG_BOT')]) {
                    withEnv(["TELEGRAM_CHAT_ID=${chatId}", "TELEGRAM_MESSAGE=${message}"]) {
                        sh(label: 'Notify Telegram', script: '''
                            set +x
                            telegram_text=$(python3 -c '
from html import escape
import os

message = escape(os.environ["TELEGRAM_MESSAGE"])
console_url = escape(os.environ["BUILD_URL"].rstrip("/") + "/console", quote=True)
number = escape(os.environ["BUILD_NUMBER"])
print(message + "\\n查看：<a href=\\"%s\\">构建日志#%s</a>" % (console_url, number))
') || exit $?
                            response=$(printf 'url = "%s"\\n' "$TG_BOT" |
                                curl --config - --silent --show-error --fail --max-time 15 \\
                                    --data-urlencode "chat_id=$TELEGRAM_CHAT_ID" \\
                                    --data-urlencode "parse_mode=HTML" \\
                                    --data-urlencode "text=$telegram_text") || exit $?
                            printf '%s' "$response" | python3 -c '
import json, os, sys
reply = json.load(sys.stdin)
message = reply.get("result", {})
if not reply.get("ok") or str(message.get("chat", {}).get("id")) != os.environ["TELEGRAM_CHAT_ID"] or not message.get("message_id"):
    sys.exit("Telegram did not confirm delivery to the expected chat")
print("Telegram confirmed delivery, message ID", message["message_id"])
'
                        ''')
                    }
                }
            }
        }
    }
}

pipeline {
    agent {
        label 'a1'
    }

    options {
        buildDiscarder(logRotator(numToKeepStr: '20'))
        disableConcurrentBuilds()
        skipDefaultCheckout(true)
        timestamps()
        timeout(time: 240, unit: 'MINUTES')
    }

    parameters {
        string(
            name: 'FULLON_REF',
            defaultValue: 'develop',
            description: 'flon-core branch or commit to compile (for example: develop or a commit SHA)',
            trim: true
        )
    }

    environment {
        DOCKER_IMG = 'floncore/funod'
        BUILD_JOBS = '15'
        FLON_LIMIT_BUILD = 'true'
        FLON_NODE_VARIANT = 'core'
        FLON_LOAD_USER_ENV = 'false'
        MODE = 'git'
        NODE_IMG_HEADER = 'local/'
        REPO = 'https://github.com/fullon-labs/flon-core.git'
    }

    stages {
        stage('Checkout build tools') {
            steps {
                git branch: 'main', url: 'https://github.com/fullon-labs/flon-docker.git'
            }
        }

        stage('Resolve build inputs') {
            steps {
                script {
                    def sourceRef = params.FULLON_REF?.trim()

                    if (!sourceRef || !(sourceRef ==~ /[A-Za-z0-9][A-Za-z0-9._\/-]*/)) {
                        error("Invalid FULLON_REF: ${sourceRef}")
                    }

                    env.FULLON_BRANCH = sourceRef
                    env.FULLON_VERSION = "ci-${env.BUILD_NUMBER}"
                    env.OUTPUT_IMAGE = "${env.NODE_IMG_HEADER}${env.DOCKER_IMG}:${env.FULLON_VERSION}"
                    currentBuild.description = "${sourceRef} -> ${env.OUTPUT_IMAGE}"

                    echo "Source ref: ${env.FULLON_BRANCH}"
                    echo "Local output image: ${env.OUTPUT_IMAGE}"
                    echo 'Build-only policy: registry credentials, login, and image push are disabled.'
                }
            }
        }

        stage('Compile flon-core') {
            steps {
                dir('flon.chain/node-build') {
                    sh '''
                        set -eu
                        test "$NODE_NAME" = a1
                        test "$JOB_NAME" = floncore-main-build
                        test "$OUTPUT_IMAGE" = "local/floncore/funod:ci-$BUILD_NUMBER"
                        test "$(nproc)" -ge "$BUILD_JOBS"
                        # a1's limited builder supports 15 jobs. The generic builder caps at 3.
                        builder=/etc/jenkins-a1/flon-core/build.sh
                        echo "1bc012a8f159b86a9eb465d2dcdabb053fd9ba7bbe62da1f25bb29c8e7594f6c  $builder" | sha256sum -c -
                        mkdir -p "${WORKSPACE}/.jenkins-home"
                        HOME="${WORKSPACE}/.jenkins-home" bash "$builder"
                        docker image inspect "${OUTPUT_IMAGE}" >/dev/null
                        docker run --pull never --rm --network none --read-only --memory=512m --cpus=1 --cap-drop ALL --security-opt no-new-privileges --entrypoint funod "$OUTPUT_IMAGE" --full-version
                    '''
                }
            }
        }
    }

    post {
        always {
            script {
                notifyTelegram('development build', params.FULLON_REF, '-4127968707')
            }
        }
        success {
            echo "Build completed. Image remains local on a1: ${env.OUTPUT_IMAGE}"
        }
        failure {
            echo 'Build failed before any registry push was attempted.'
        }
    }
}
