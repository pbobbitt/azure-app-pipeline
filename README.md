# Stop Updating the Cloud by Hand

**How does a small team get updates out without depending on one person?** When releases are done by hand, an update has to wait for whoever knows the steps, and that person usually needs a lot of access to do it. For this project I built a pipeline that puts a web app on Azure whenever code is merged, along with the Terraform that builds everything the app runs on.

<a href="https://www.linkedin.com/in/patrickbobbitt"><img src="https://raw.githubusercontent.com/pbobbitt/pbobbitt/main/assets/badges/linkedin-profile.png" height="20" alt="LinkedIn"></a> <a href="mailto:patrickbobbitt.tech+github@gmail.com"><img src="https://raw.githubusercontent.com/pbobbitt/pbobbitt/main/assets/badges/email.png" height="20" alt="Email"></a> <a href="https://www.credly.com/users/patrick-bobbitt"><img src="https://raw.githubusercontent.com/pbobbitt/pbobbitt/main/assets/badges/top-certs.png" height="20" alt="My top certifications"></a>

<p align="center"><img src="assets/end-to-end.gif" width="100%" alt="Screen recording of the whole process. It opens on the finished site, then goes back to an Azure account with only the bootstrap layer. A Terraform command adds seven resources, the infra group appears with the server plan and web app inside, GitHub Actions builds and deploys the app, and the site is live."><br><i>The waiting is cut out. Building took about 3 minutes, and deploying took just under 3.</i></p>

<p align="center">
<img src="https://raw.githubusercontent.com/pbobbitt/pbobbitt/main/assets/badges/terraform.png" height="20" alt="Terraform">
<img src="assets/github-actions.png" height="20" alt="GitHub Actions">
<img src="https://raw.githubusercontent.com/pbobbitt/pbobbitt/main/assets/badges/azure-app-service.png" height="20" alt="Azure App Service">
<img src="https://raw.githubusercontent.com/pbobbitt/pbobbitt/main/assets/badges/entra-id.png" height="20" alt="Microsoft Entra ID">
</p>

## What this solves for a business

<p align="center"><img src="assets/by-hand-vs-terraform.png" width="100%" alt="One small change, two ways to make it. The change is moving to another Azure region because the first one was full. By hand, you start over in the portal with no preview, can miss settings, and later nobody knows why it was done. In Terraform, the location changes from westus2 to westus3, the plan shows what will be added before it is built, the setup stays the same, and the commit message records the reason. That makes it repeatable, reviewable, consistent and traceable."></p>

**Updates go out the same way every time.** A developer merges to `main`, and GitHub builds the app and deploys it to Azure. Nobody has to copy files to a server or remember which step comes next, so a small fix doesn't have to wait until the right person is free. Every release is also tied to a change in GitHub. If something breaks after an update, the team can see what changed, when, and who merged it.

**There's no Azure password to lose.** A password saved in a deployment tool has to be stored, replaced before it expires, and changed if it ever leaks. This pipeline signs in with OpenID Connect (OIDC), which gives it short-lived access each time it runs. That access only covers deploying to this one web app, so a mistake in the pipeline can't reach the rest of the company's Azure account.

**The setup can be rebuilt and shared.** If an environment was put together by clicking through the Azure portal, the only record of it might be in one person's head. Here it's written in Terraform, so the team can review a change before it's made and build the same thing again if it's lost. The record of what's been built is kept in shared storage, which lets more than one developer work on it.

**You can stop paying for what you aren't using.** A test environment often gets used for a few days and then left running. The server I used costs around $12 a month, which isn't much for one app, but it adds up when every project has its own and the servers get bigger. I split the project in two so the server can be removed when nobody needs it, without losing the pipeline's access or the record of what was built.

## How it works

<p align="center"><img src="assets/pipeline.png" width="100%" alt="Pipeline diagram. A merge to main starts GitHub Actions, which builds the app. Actions reads three Azure IDs from GitHub Secrets and signs in to Azure with OIDC, without a password, using an identity that trusts one repo and branch. It then deploys the new code to a Python web app on App Service. The identity can only deploy to that web app. The identity and the storage for infra's Terraform state are in the bootstrap layer, which stays for the life of the project. The web app and the server it runs on are in the infra layer, which is stateless and safe to tear down. Terraform builds both layers. It is run by a developer, and its remote state lets many devs edit it."></p>

<p align="center"><img src="assets/push-to-live.gif" width="100%" alt="Screen recording of a git push updating the site. The old white page is showing, git push runs in the terminal, GitHub Actions builds and deploys the app in 1 minute 8 seconds, and a refresh shows the new blue page."><br><i>Once the app is up, a push to <code>main</code> is all it takes to update it.</i></p>

**Bootstrap** is the part that stays for the life of the project. It holds the storage for Terraform's state and the identity GitHub uses to sign in to Azure. Both are needed for as long as the project exists, and they cost very little to keep.

**Infra** is the part that can be torn down. It holds the web app and the server it runs on. The server is what costs money for as long as it's up, so this is the layer to destroy when the app isn't needed and build again when it is.

I didn't start with this split. At first the identity was in the same Terraform folder as the app, so destroying the app also destroyed the pipeline's way into Azure. A new identity comes with a new ID, which meant updating GitHub after a rebuild too. Moving it into bootstrap let the app come and go without breaking the pipeline.

## Sharing the work with another developer

I was using multiple computers for this, and it got me thinking about how I'd collaborate with someone else. Terraform keeps a state file that tracks what it has built. If that file only exists on my computer, a teammate's Terraform has no idea the app is already there and would try to build it a second time.

I moved infra's state into Azure Storage so every computer works from the same record. Azure also locks the state while someone is making a change, so two people can't update it at the same time and leave it in a mess. Terraform is still run manually, but it doesn't have to be run by me. Another developer would need the code and the right access in Azure.

## Signing in with OIDC

Each time the pipeline runs, GitHub gives it a signed token that says which repo and branch it came from. Azure compares that with the one repo and branch I told it to trust. If they match, the pipeline gets access for a short time, and there's nothing left over to steal once it expires.

GitHub Secrets holds the three IDs the pipeline needs to find the right place in Azure: the client, the tenant and the subscription. None of them is a password, and having all three wouldn't be enough to sign in. Keeping them in secrets also hides them in the pipeline's logs.

The identity itself has one role, Website Contributor, on one web app. It can't open the state storage or create anything new in the account.

<details><summary><picture><img src="assets/plus.png" height="18" align="absmiddle" alt=""></picture> <b>See the secrets in GitHub</b></summary>

<p align="center"><img src="screenshots/github-secrets.png" width="80%" alt="Repository secrets in GitHub, listing AZURE_CLIENT_ID, AZURE_SUBSCRIPTION_ID and AZURE_TENANT_ID"><br><i>The three IDs. There's no password or key in the list.</i></p>

</details>

## What broke along the way

**Azure didn't recognize my repo.** Sign-in kept failing with "no matching federated identity record found". I had told Azure to trust `repo:owner/name`, the format I'd seen in examples. The pipeline log showed that GitHub was sending ID numbers along with the names:

```text
repo:<owner>@<owner-id>/<repo>@<repo-id>:ref:refs/heads/main
```

Azure needs an exact match. My first fix had the ID numbers but left off the branch at the end, so it failed too. Once Terraform had the whole line from the log, the sign-in worked. It was frustrating at the time, but it's also what keeps another repo, or even another branch in this one, from deploying to the app.

**The deploy passed, but the site gave a 503.** A green check in GitHub only told me the files had been sent. The logs pointed at the startup command, so I tried changing its path to my `src/` folder, and that didn't help. When I looked at the files on the server with Kudu, there was no `src/` folder there at all. I moved `app.py` and `startup.sh` to the top of the repo, took my custom command back out, and the page loaded a few minutes later.

<details><summary><picture><img src="assets/plus.png" height="18" align="absmiddle" alt=""></picture> <b>See what was on the server</b></summary>

<p align="center"><img src="screenshots/server-files.png" width="90%" alt="Kudu file manager showing /home/site/wwwroot with five files and no src folder"><br><i>The app's folder in Kudu while the site was down. My code was supposed to be in <code>src/</code>, and it isn't in the list.</i></p>

</details>

**Terraform couldn't delete what it didn't know about.** I had first connected GitHub through the Azure portal, which created its own identity in the background. Terraform had no record of it, so `terraform destroy` failed with a conflict. I removed the portal connection and wrote the identity in Terraform. It showed me why a team has to agree on one way to make changes, because a quick fix in the portal can get in the way of everyone using the code.

**The first two regions didn't work out.** In East US 2, my new account's limit for this size of server was zero. The next region had none free. The location is one line in Terraform, so I changed it to West US 3 and ran it again.

## What I'd do before a business relied on it

**Deploy when a new app starts.** A rebuilt web app comes up empty, because the pipeline only runs when someone pushes code. For now I start the pipeline by hand after a rebuild. I'd like a new app to pull the latest code by itself, the way a setup script runs the first time a computer starts.

**Give the app's files a permanent home.** The test app only writes a small file to its own disk, and that's deleted along with infra. An app with real data would need its storage or database outside of the layer that gets torn down.

**Move bootstrap's own state.** The storage has to exist before it can hold any state, so bootstrap's state file is still on one computer. That's fine for a layer that rarely changes, but a team would want it shared too. The secret for Microsoft sign-in also ends up in infra's state, so only the people running Terraform should be able to open that storage.

## Look closer

<details><summary><picture><img src="assets/plus.png" height="18" align="absmiddle" alt=""></picture> <b>Where everything lives</b></summary>

| Path | What it does |
|---|---|
| `bootstrap/` | State storage, GitHub's identity and the repo it trusts |
| `infra/` | The web app, its plan, Microsoft sign-in and the deploy role |
| `.github/workflows/deploy.yml` | Builds the app, signs in to Azure and deploys |
| `app.py`, `templates/`, `startup.sh`, `requirements.txt` | A small Flask page that shows its settings and checks it can write to storage |

</details>

## Let's connect

I'm always happy to talk about cloud, networking or homelabs.

<a href="https://www.linkedin.com/in/patrickbobbitt"><img src="https://raw.githubusercontent.com/pbobbitt/pbobbitt/main/assets/badges/linkedin-profile.png" height="20" alt="LinkedIn"></a> <a href="mailto:patrickbobbitt.tech+github@gmail.com"><img src="https://raw.githubusercontent.com/pbobbitt/pbobbitt/main/assets/badges/email.png" height="20" alt="Email"></a>
