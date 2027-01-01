PROJECT_ROOT=projects/$(PROJECT)
UPGRADE_REPO=build/$(PROJECT)/
MORPHIA_VERSION?=3.0.0-SNAPSHOT
comma:=,
# a project's own rewrite.yml (copied in by its prep.sh) defines dev.morphia.upgrade.Harness, which runs after the upgrade
RECIPES=dev.morphia.UpgradeToMorphia30$(if $(wildcard $(PROJECT_ROOT)/rewrite.yml),$(comma)dev.morphia.upgrade.Harness)

$(info HOME=$(HOME))

# a bare `make` runs the default goal, morphia
ifneq ($(filter morphia,$(or $(MAKECMDGOALS),morphia)),)
	export PROJECT := morphia
endif

ifneq ($(filter javabot,$(MAKECMDGOALS)),)
	export PROJECT := javabot
endif

morphia: upgrade
javabot: upgrade

log:
	@echo "upgrading $(PROJECT)"

# baseline proves the sources compile before the rewrite, so a failure in build can only come from the recipes
upgrade: log checkout prep baseline rewrite post build

prep:
	@[ ! -f $(PROJECT_ROOT)/prep.sh ] || bash $(PROJECT_ROOT)/prep.sh

# post.sh adjusts what the rewrite produced for what no user's code does, such as a test suite's use of internals
post:
	@[ ! -f $(PROJECT_ROOT)/post.sh ] || bash $(PROJECT_ROOT)/post.sh

baseline:
	@echo "*** Building $(PROJECT) before the rewrite"
	@cd $(UPGRADE_REPO) ; mvn -e clean test-compile

rewrite:
	@echo "*** Rewriting $(PROJECT)"
	@cd $(UPGRADE_REPO) ; mvn -e \
		org.openrewrite.maven:rewrite-maven-plugin:run \
		-Drewrite.recipeArtifactCoordinates=dev.morphia.morphia:morphia-rewrite:$(MORPHIA_VERSION) \
		-Drewrite.activeRecipes=$(RECIPES) \
		-Drewrite.recipeChangeLogLevel=DEBUG \
		-Drewrite.exportDatatables=true \
		-Drewrite.exclusions=target/generated-*
	@cd $(UPGRADE_REPO) ; mvn spotless:apply || true
	@# build's clean would delete target/, so the datatables move out beside the clone
	@rm -rf build/datatables/$(PROJECT) && mkdir -p build/datatables
	@[ ! -d $(UPGRADE_REPO)target/rewrite/datatables ] || mv $(UPGRADE_REPO)target/rewrite/datatables build/datatables/$(PROJECT)

build:
	@echo "*** Building $(PROJECT)"
	@cd $(UPGRADE_REPO) ; mvn -e clean test-compile
	@# a build that still resolves 2.x would compile code the upgrade never touched
	@cd $(UPGRADE_REPO) ; mvn -q dependency:tree -Dincludes=dev.morphia.morphia:morphia-core -DoutputFile=target/morphia-core.txt
	@grep -q 'morphia-core:jar:3\.' $(UPGRADE_REPO)target/morphia-core.txt \
		|| { echo "*** $(PROJECT) doesn't build against Morphia 3:"; cat $(UPGRADE_REPO)target/morphia-core.txt; exit 1; }

# without a project the path is build/, inside this repository, and the reset below would wipe it
checkout: $(UPGRADE_REPO)
	$(if $(PROJECT),,$(error checkout needs a project: make morphia or make javabot))
	@echo "*** Preparing repository for $(PROJECT)"
	@cd $(UPGRADE_REPO) && git reset -q --hard && git clean -fdq

$(UPGRADE_REPO):
	@git clone --depth 1 $(shell cat ${PROJECT_ROOT}/git) $@

reset:
	@PROJECT=morphia $(MAKE) -s checkout
	@PROJECT=javabot $(MAKE) -s checkout

clean:
	rm -rf $(UPGRADE_REPO)

mrclean:
	rm -rf build/

.PHONY: log prep baseline rewrite post build checkout reset clean

# the stages of upgrade run in the order it lists them, which only a serial make keeps
.NOTPARALLEL:
