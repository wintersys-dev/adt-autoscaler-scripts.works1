#!/bin/sh
#: Name:        ScalingUpdateEvent.sh
#: Purpose:     Wintersys Agile Deployment Toolkit script (ScalingUpdateEvent.sh).
#: Author:      Peter Winter
#: Date:        16/12/2026
#: Version:     1.0
#:
#: Usage:       ScalingUpdateEvent.sh [options]
#:              ScalingUpdateEvent.sh [-h|--help]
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

CLOUDHOST="$(${HOME}/utilities/config/ExtractConfigValue.sh 'CLOUDHOST')"
BUILD_IDENTIFIER="$(${HOME}/utilities/config/ExtractConfigValue.sh 'BUILDIDENTIFIER')"
REGION="$(${HOME}/utilities/config/ExtractConfigValue.sh 'REGION')"

new_scale_value="${1}"

if [ "${new_scale_value}" = "" ]
then
        exit
fi

if [ ! -d ${HOME}/runtime/scaling ]
then
        "${MKDIR}" ${HOME}/runtime/scaling
fi

"${TOUCH}" ${HOME}/runtime/scaling/STATIC_SCALE:${new_scale_value}
no_autoscaler="$(${HOSTNAME} | ${SED} -e 's:NO-::' -e 's:-as.*::')"
${HOME}/services/datastore/operations/DeleteFromDatastore.sh "scaling" "*autoscaler-${no_autoscaler}*/STATIC_SCALE*" "local" "scaling-${CLOUDHOST}-${REGION}"
${HOME}/services/datastore/operations/PutToDatastore.sh "scaling" "${HOME}/runtime/scaling/STATIC_SCALE:${new_scale_value}" "autoscaler-${no_autoscaler}" "local" "no" "scaling-${CLOUDHOST}-${REGION}"
