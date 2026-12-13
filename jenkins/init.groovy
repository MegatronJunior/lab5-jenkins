import jenkins.model.Jenkins
import hudson.security.HudsonPrivateSecurityRealm
import hudson.security.FullControlOnceLoggedInAuthorizationStrategy
import com.cloudbees.plugins.credentials.CredentialsScope
import com.cloudbees.plugins.credentials.SystemCredentialsProvider
import com.cloudbees.plugins.credentials.domains.Domain
import com.cloudbees.plugins.credentials.impl.UsernamePasswordCredentialsImpl
import com.cloudbees.jenkins.plugins.sshcredentials.impl.BasicSSHUserPrivateKey
import org.jenkinsci.plugins.plaincredentials.impl.StringCredentialsImpl
import hudson.util.Secret
import hudson.model.ParametersDefinitionProperty
import hudson.model.StringParameterDefinition
import org.jenkinsci.plugins.workflow.job.WorkflowJob
import org.jenkinsci.plugins.workflow.cps.CpsFlowDefinition
import org.allurereport.jenkins.tools.AllureCommandlineInstallation

def j = Jenkins.get()
def realm = j.getSecurityRealm()
if (!(realm instanceof HudsonPrivateSecurityRealm)) {
    realm = new HudsonPrivateSecurityRealm(false)
    j.setSecurityRealm(realm)
}
if (realm.getUser('admin') == null) {
    realm.createAccount('admin', System.getenv('JENKINS_ADMIN_PASSWORD'))
}
def auth = new FullControlOnceLoggedInAuthorizationStrategy()
auth.setAllowAnonymousRead(false)
j.setAuthorizationStrategy(auth)
j.setNumExecutors(2)

def store = SystemCredentialsProvider.getInstance().getStore()
def domain = Domain.global()
def credentials = [
    new UsernamePasswordCredentialsImpl(CredentialsScope.GLOBAL, 'nexus_cred', 'Nexus', 'admin', System.getenv('NEXUS_PASSWORD')),
    new StringCredentialsImpl(CredentialsScope.GLOBAL, 'sonar_token', 'SonarQube', Secret.fromString(System.getenv('SONAR_TOKEN'))),
    new BasicSSHUserPrivateKey(CredentialsScope.GLOBAL, 'deploy_ssh', 'root', new BasicSSHUserPrivateKey.DirectEntryPrivateKeySource(new String(System.getenv('DEPLOY_SSH_KEY_B64').decodeBase64(), 'UTF-8')), '', 'Deployment host')
]
credentials.each { credential ->
    def previous = store.getCredentials(domain).find { it.id == credential.id }
    if (previous == null) {
        store.addCredentials(domain, credential)
    } else {
        store.updateCredentials(domain, previous, credential)
    }
}

def allure = j.getDescriptorByType(AllureCommandlineInstallation.DescriptorImpl.class)
allure.setInstallations(new AllureCommandlineInstallation('Allure 2', '/opt/allure', []))

['lab5-build': 'Jenkinsfile.build', 'lab5-deploy': 'Jenkinsfile.deploy'].each { name, file ->
    def job = j.getItem(name) ?: j.createProject(WorkflowJob.class, name)
    job.setDefinition(new CpsFlowDefinition(new File('/opt/lab5/' + file).text, true))
    if (name == 'lab5-deploy' && job.getProperty(ParametersDefinitionProperty.class) == null) {
        job.addProperty(new ParametersDefinitionProperty([
            new StringParameterDefinition('ARTIFACT_PATH', ''),
            new StringParameterDefinition('ARTIFACT_SHA256', ''),
            new StringParameterDefinition('SOURCE_COMMIT', '')
        ]))
    }
    job.save()
}
j.save()
