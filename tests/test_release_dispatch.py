import pathlib,unittest,re
class Dispatch(unittest.TestCase):
 def test_only_a1_compiles(self):
  source=pathlib.Path('Jenkinsfile.release').read_text()
  self.assertIn('agent none',source);self.assertIn("job: 'flon-core-release-a1'",source)
  self.assertNotIn('node-build',source);self.assertNotIn('docker ',source);self.assertNotIn("label 'a3'",source)
 def test_failure_and_publication_boundaries(self):
  source=pathlib.Path('Jenkinsfile.release').read_text()
  self.assertIn('propagate: true',source);self.assertIn('wait: true',source)
  self.assertIn("env.GITHUB_DELETED == 'false'",source)
  self.assertIn("def publish = !preflight &&",source)
  self.assertIn("booleanParam(name: 'PUBLISH_RELEASE', defaultValue: false",source)
  self.assertIn("booleanParam(name: 'PUBLISH_RELEASE', value: publish)",source)
 def test_tag_format(self):
  p=r'v?[0-9]+\.[0-9]+\.[0-9]+(?:-[0-9A-Za-z][0-9A-Za-z.-]*)?'
  for tag in ['v0.9.9','v1.0.0-rc.1']:self.assertIsNotNone(re.fullmatch(p,tag))
  for tag in ['main','v1.0.0;id','refs/heads/main','']:self.assertIsNone(re.fullmatch(p,tag))
if __name__=='__main__':unittest.main()
