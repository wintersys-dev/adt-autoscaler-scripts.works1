#!/bin/sh
#: Name:        InstallCloudhostTools.sh
#: Purpose:     This script will install the tools for the selected cloudhost.
#: Author:      Peter Winter
#: Date:        16/12/2026
#: Version:     1.0
#:
#: Usage:       InstallCloudhostTools.sh [options]
#:              InstallCloudhostTools.sh [-h|--help]
###################################################################################
# License Agreement:
# This file is part of The Wintersys Agile Deployment Toolkit.
# The Agile Deployment Toolkit is free software: you can redistribute it and/or modify
# it under the terms of the GNU General Public License as published by
# the Free Software Foundation, either version 3 of the License, or
# (at your option) any later version.
# The Agile Deployment Toolkit is distributed in the hope that it will be useful,
# but WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
# GNU General Public License for more details.
# You should have received a copy of the GNU General Public License
# along with The Agile Deployment Toolkit.  If not, see <http://gnu.org>.
HOME="$(cat /home/homedir.dat)"
[ -r "${HOME}/utilities/config/Environment.sh" ] && . "${HOME}/utilities/config/Environment.sh"

if [ "${1}" = "-h" ] || [ "${1}" = "--help" ]
then
        "${GREP:-grep}" '^#:' "$0" | "${CUT:-cut}" -c 4-
        exit 0
fi


if [ "${1}" != "" ]
then
	buildos="${1}"
fi

if [ "${buildos}" = "" ]
then
	BUILDOS="$(${HOME}/utilities/config/ExtractConfigValue.sh 'BUILDOS')"
else 
	BUILDOS="${buildos}"
fi

CLOUDHOST="$(${HOME}/utilities/config/ExtractConfigValue.sh 'CLOUDHOST')"

if [ "${CLOUDHOST}" = "digitalocean" ]
then
	"${ECHO}" "${0} $(${DATE}): Building for the Digital Ocean provider" 
	${HOME}/installation/InstallDoctl.sh ${BUILDOS}
	"${CHMOD}" 400 {HOME}/.config/doctl/config.yaml
	"${TOUCH}" ${HOME}/DROPLET
fi

if [ "${CLOUDHOST}" = "exoscale" ]
then
	"${ECHO}" "${0} $(${DATE}): Building for the Exoscale provider" 
	${HOME}/installation/InstallExo.sh ${BUILDOS}
	"${CHMOD}" 400 ${HOME}/.config/exoscale/exoscale.toml 
	"${TOUCH}" ${HOME}/EXOSCALE
fi


if [ "${CLOUDHOST}" = "linode" ] && [ "$(${HOME}/utilities/config/ExtractBuildStyleValues.sh "ORCHESTRATION_TOOL" | ${AWK} -F':' '{print $NF}')" = "cli" ]
then
	"${ECHO}" "${0} $(${DATE}): Building for the Linode provider" 
	${HOME}/installation/InstallLinodeCLI.sh ${BUILDOS}
	"${CHMOD}" 400 ${HOME}/.config/linode-cli 
	"${TOUCH}" ${HOME}/LINODE
fi

if [ "${CLOUDHOST}" = "vultr" ]
then
	"${ECHO}" "${0} $(${DATE}): Building for the Vultr provider" 
	${HOME}/installation/InstallGo.sh ${BUILDOS}
	${HOME}/installation/InstallVultr.sh ${BUILDOS}
	"${TOUCH}" ${HOME}/VULTR
fi
