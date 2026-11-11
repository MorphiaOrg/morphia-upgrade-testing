PROJECT_ROOT=projects/$(PROJECT)
MORPHIA_UPGRADE_REPO=build/$(PROJECT)/

$(info HOME=$(HOME))

all: morphia javabot

morphia:
	@PROJECT=$@ $(MAKE) upgrade

javabot:
	@PROJECT=$@ $(MAKE) upgrade

log:
	@echo "upgrading $(PROJECT)"

upgrade: log checkout rewrite build

rewrite:
	@echo "*** Rewriting $(PROJECT)"
	[ -f $(PROJECT_ROOT)/prep.sh ] && sh $(PROJECT_ROOT)/prep.sh || true

	@cd $(MORPHIA_UPGRADE_REPO) ; mvn -e \
		org.openrewrite.maven:rewrite-maven-plugin:run \
		-Drewrite.recipeArtifactCoordinates=dev.morphia.morphia:morphia-rewrite:3.0.0-SNAPSHOT \
		-Drewrite.activeRecipes=dev.morphia.UpgradeToMorphia30,dev.morphia.InternalOnly \
		-Drewrite.recipeChangeLogLevel=DEBUG \
		-Drewrite.exportDatatables=true \
		-Drewrite.exclusions=target/generated-* && \
		mvn spotless:apply || true

build:
	@echo "*** Building $(PROJECT)"
	@cd $(MORPHIA_UPGRADE_REPO) ; mvn -e clean test-compile

checkout: $(MORPHIA_UPGRADE_REPO)
	@echo "*** Preparing repository for $(PROJECT)"
	@[ -d $(MORPHIA_UPGRADE_REPO) ] && cd $(MORPHIA_UPGRADE_REPO) && git reset --hard || true

$(MORPHIA_UPGRADE_REPO):
	@git clone --depth 1 $(shell cat ${PROJECT_ROOT}/git) $@

reset:
	@PROJECT=morphia $(MAKE) -s checkout
	@PROJECT=javabot $(MAKE) -s checkout

clean:
	rm -rf $(MORPHIA_UPGRADE_REPO)

.PHONY: log rewrite build reset