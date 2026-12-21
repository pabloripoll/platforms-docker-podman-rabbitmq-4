# This Makefile requires GNU Make.
MAKEFLAGS += --silent

# Linux / macOS / WSL2 codes for rendering colors
C_BLU := '\033[0;34m'
C_GRN := '\033[0;32m'
C_RED := '\033[0;31m'
C_YEL := '\033[0;33m'
C_END := '\033[0m'

# Environment constants
include .env

# Helpers
DIR_ROOT=$(patsubst %/,%,$(dir $(realpath $(firstword $(MAKEFILE_LIST)))))
DIR_BASENAME=$(shell basename $(DIR_ROOT))

# -------------------------------------------------------------------------------------------------
#  Help
# -------------------------------------------------------------------------------------------------
.PHONY: help

help: ## shows this Makefile help message
	@echo "Usage: $$ make "${C_GRN}"[target]"${C_END}
	@echo ${C_GRN}"Targets:"${C_END}
	@awk 'BEGIN {FS = ":.*?## "} /^[a-zA-Z0-9_-]+:.*?## / {printf "$$ make \033[0;33m%-30s\033[0m %s\n", $$1, $$2}' ${MAKEFILE_LIST} | column -t -c 2 -s ':#'

# -------------------------------------------------------------------------------------------------
#  System
# -------------------------------------------------------------------------------------------------
.PHONY: local-info local-ownership local-ownership-set

local_ip ?= $(word 1,$(shell hostname -I))
local-info: ## shows local machine ip and container ports set
	@echo ${C_BLU}"Local Hostname:"${C_END} ${C_YEL}"$(local_ip)"${C_END}

user ?= ${USER}
group ?= root
local-ownership: ## shows local ownership
	@echo $(user):$(group)

local-ownership-set: ## sets recursively local root directory ownership
	$(SUDO) chown -R ${user}:${group} $(DIR_ROOT)/

# -------------------------------------------------------------------------------------------------
#  Networking
# -------------------------------------------------------------------------------------------------
.PHONY: networks-list network-create network-info network-destroy

networks-list: ## lists all local networks
	$(ENGINE) network ls

network-create: ## creates a network
	$(ENGINE) network create --driver bridge $(SERVICE_LEAD)-$(SERVICE_CNET)

network-info: ## shows network information
	$(ENGINE) network inspect $(SERVICE_LEAD)-$(SERVICE_CNET) --format '{{json .Containers}}'

network-destroy: ## destroys network
	$(ENGINE) network rm $(SERVICE_LEAD)-$(SERVICE_CNET)

# -------------------------------------------------------------------------------------------------
#  Broker Service
# -------------------------------------------------------------------------------------------------
.PHONY: broker-hostcheck broker-info broker-set broker-create broker-network broker-ssh broker-start broker-stop broker-destroy

broker-hostcheck: ## shows this project ports availability on local machine for container
	cd ./platforms/$(BROKER_PLTF) && $(MAKE) hostcheck

broker-info: ## shows the container relevant information
	cd ./platforms/$(BROKER_PLTF) && $(MAKE) info

broker-set: ## sets the enviroment file to build the container
	cd ./platforms/$(BROKER_PLTF) && $(MAKE) env-set

broker-build: ## builds and ensures changes in the file, build steps, or copied-in files are applied
	cd ./platforms/$(BROKER_PLTF) && $(MAKE) build

broker-create: ## starts up or creates the container for running in detached mode
	cd ./platforms/$(BROKER_PLTF) && $(MAKE) up

broker-network: ## starts up into an existing custom network for container-to-container communication, runnning in detached mode
	cd ./platforms/$(BROKER_PLTF) && $(MAKE) clear network

broker-ssh: ## enters the container shell
	cd ./platforms/$(BROKER_PLTF) && $(MAKE) ssh

broker-start: ## starts the container running
	cd ./platforms/$(BROKER_PLTF) && $(MAKE) start

broker-stop: ## stops the container but its assets will not be destroyed
	cd ./platforms/$(BROKER_PLTF) && $(MAKE) stop

broker-restart: ## restarts the running container
	cd ./platforms/$(BROKER_PLTF) && $(MAKE) restart

broker-down: ## stops and removes the container, network and volume established
	@echo ${C_RED}"Attention!"${C_END};
	@echo ${C_YEL}"You're about to stop and remove the "${C_BLU}"$(BROKER_PLTF)"${C_END}" container with its network and volume."${C_END};
	@echo -n ${C_RED}"Are you sure to proceed? "${C_END}"[y/n]: " && read response && if [ $${response:-'n'} != 'y' ]; then \
        echo ${C_GRN}"O.K.! $(BROKER_CAAS) container continues with its latest status."${C_END}; \
    else \
		cd ./platforms/$(BROKER_PLTF) && $(MAKE) clear; \
		echo ${C_GRN}"O.K.! $(BROKER_CAAS) container has been down and cleared."${C_END}; \
	fi

broker-destroy: ## destroys completely the container with its data
	@echo ${C_RED}"Attention!"${C_END};
	@echo ${C_YEL}"You're about to remove the "${C_BLU}"$(BROKER_PLTF)"${C_END}" container and delete its image resource."${C_END};
	@echo -n ${C_RED}"Are you sure to proceed? "${C_END}"[y/n]: " && read response && if [ $${response:-'n'} != 'y' ]; then \
        echo ${C_GRN}"K.O.! $(BROKER_CAAS) container has been stopped but not destroyed."${C_END}; \
    else \
		cd ./platforms/$(BROKER_PLTF) && $(MAKE) clear destroy; \
		echo ${C_GRN}"O.K.! $(BROKER_CAAS) container continues with its latest status."${C_END}; \
		echo -n ${C_YEL}"Do you want to clear $(ENGINE) cache? "${C_END}"[y/n]: " && read response && if [ $${response:-'n'} != 'y' ]; then \
			echo ${C_YEL}"The following command is delegated to be executed by user:"${C_END}; \
			echo "$$ $(ENGINE_COMMAND) system prune"; \
		else \
			$(ENGINE_COMMAND) system prune -f; \
			echo ${C_GRN}"O.K.! $(ENGINE) cache has been cleared up."${C_END}; \
		fi \
	fi

# -------------------------------------------------------------------------------------------------
#  Repository Helper
# -------------------------------------------------------------------------------------------------
.PHONY: repo-flush repo-commit

bounded_directory := $(strip $(API_BIND))
display_directory := $(subst ../../../,,$(bounded_directory))
repo-detach: ## echoes detaching command for sub-repository directory to be not tracked by git
	@echo ${C_YEL}"Detach sub-repository directory content from platforms repository command example:"${C_END}
	@echo ${C_YEL}"$$"${C_END}" git rm -r --cached -- \"$(display_directory)/*\" \":(exclude)$(display_directory)/.gitkeep\""

repo-flush: ## echoes clearing commands for git repository cache on local IDE
	@echo ${C_YEL}"Clear repository cache from untracked files:"${C_END}
	@echo ${C_YEL}"$$"${C_END}" git rm -rf --cached .; git add .; git commit -m \"maint: cache cleared for untracked files\""

repo-commits: ## echoes common git commands
	@echo ${C_YEL}"For comment fixing over already pushed commit:"${C_END}
	@echo ${C_YEL}"$$"${C_END}" git commit --amend"
	@echo ${C_YEL}"$$"${C_END}" git push --force origin [branch]"
	@echo ""
	@echo ${C_YEL}"Common commands for creating commits:"${C_END}
	@echo ${C_YEL}"$$"${C_END}" git add . && git commit -m \"feat: ... \""
