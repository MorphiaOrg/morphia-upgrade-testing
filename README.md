# Morphia Upgrade Testing
This project exists to automatically run the [openrewrite](https://docs.openrewrite.org/) recipe to assist when upgrading from 2.x to 
the upcoming 3.0 release.  Failures in the actions are likely and most likely indicate areas that need to have a recipe written to 
migrate.  Not every change can be automated so failures are likely a permanent issue.  

### Testing your own project
If you have a project that you would like to include in these runs to see how far off the upgrade process is, please file a pull request with 
the information listed below.

Each project needs a folder in ./projects.  The bare minimum require is a file called `git` that contains the git repository url 
for your project.  The git url should include the hash of the branch/version you want to test against.  When you have that in place, 
you'll need to update the [build workflow](.github/workflows/build.yml) to include your named project in the matrix definition.

`make <project>` clones the project, builds it, runs `dev.morphia.UpgradeToMorphia30`, and builds it again. A project folder can
adjust the run with these optional files, as morphia's and javabot's do:

- `prep.sh` runs before the first build, to set the project up for the upgrade, such as a step the migration guide asks users to take
  first.
- `rewrite.yml` defines a recipe named `dev.morphia.upgrade.Harness`, which `prep.sh` copies to the project's root. It runs after the
  upgrade, to remove code no user migration has, such as tests of Morphia's internals.
- `post.sh` runs after the upgrade, to make a change by hand that the recipe marks for a person to finish.

What still fails to compile after that is a gap in the recipes.

> [!NOTE]
> This build assumes a maven based build because that's what I use.  If you use gradle, or heaven forfend, something else, you'll need 
> to provide your own `build.sh` in your project's folder to build/run properly.

If you would like to use this framework to test your own project but can't, for whatever, go the pull request route (maybe your project is 
private so it's invisible from this project), you have a couple of options.  Make the changes listed above.  You can either fork the 
project and run the actions under your own credentials/org or you can simply run it manually locally with the `test-local.sh` script like so:

```shell
./test-local.sh myprivateproject
```

This is run it all in the local filesystem.  If you have [act](https://github.com/nektos/act) installed (in this case, it's installed as 
an [extension]() to github's `gh` tool), you can run it locally like this:

```shell
gh act --matrix project:myprivateproject | grep -vE "::debug::"
```

> [!NOTE]
> You will need docker installed for this to work. The grep isn't entirely necessary but act (currently) emits a lot of debug statements that tend to occlude any useful information coming out of the action run.
