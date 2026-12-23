from pathlib import Path
import unittest


class MainValidation(unittest.TestCase):
    def test_a1_resource_limits(self):
        pipeline = Path('Jenkinsfile').read_text()
        for setting in ("label 'a1'", "BUILD_JOBS = '15'", "FLON_LIMIT_BUILD = 'true'",
                        "timeout(time: 240, unit: 'MINUTES')", '/etc/jenkins-a1/flon-core/build.sh',
                        'sha256sum -c -', 'bash "$builder"'):
            self.assertIn(setting, pipeline)

    def test_local_only(self):
        pipeline = Path('Jenkinsfile').read_text().split('pipeline {', 1)[1]
        self.assertIn("NODE_IMG_HEADER = 'local/'", pipeline)
        self.assertIn('local/floncore/funod:ci-$BUILD_NUMBER', pipeline)
        self.assertIn('--entrypoint funod "$OUTPUT_IMAGE" --full-version', pipeline)
        for forbidden in ('docker push', 'docker login', 'ghcr.io', 'PUBLISH_RELEASE',
                          'flon-core-release-a1', 'kubectl ', "label 'a3'"):
            self.assertNotIn(forbidden, pipeline)
