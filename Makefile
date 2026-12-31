PROJECT_ROOT=projects/$(PROJECT)
UPGRADE_REPO=build/$(PROJECT)/
MORPHIA_VERSION?=3.0.0-SNAPSHOT

$(info HOME=$(HOME))

ifneq ($(filter morphia,$(MAKECMDGOALS)),)
	export PROJECT := morphia
endif

ifneq ($(filter javabot,$(MAKECMDGOALS)),)
	export PROJECT := javabot
endif

all: morphia javabot

morphia: upgrade
javabot: upgrade

log:
	@echo "upgrading $(PROJECT)"

# baseline proves the sources compile before the rewrite, so a failure in build can only come from the recipes
upgrade: log checkout prep baseline rewrite build

prep:
	@[ ! -f $(PROJECT_ROOT)/prep.sh ] || bash $(PROJECT_ROOT)/prep.sh

baseline:
	@echo "*** Building $(PROJECT) before the rewrite"
	@cd $(UPGRADE_REPO) ; mvn -e clean test-compile

rewrite:
	@echo "*** Rewriting $(PROJECT)"
	@cd $(UPGRADE_REPO) ; mvn -e \
		org.openrewrite.maven:rewrite-maven-plugin:run \
		-Drewrite.recipeArtifactCoordinates=dev.morphia.morphia:morphia-rewrite:$(MORPHIA_VERSION) \
		-Drewrite.activeRecipes=dev.morphia.UpgradeToMorphia30,dev.morphia.InternalOnly \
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

checkout: $(UPGRADE_REPO)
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

.PHONY: log prep baseline rewrite build checkout reset clean
