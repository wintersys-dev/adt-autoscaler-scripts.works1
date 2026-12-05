#!/bin/sh
#: Name:        UpdateIPs.sh
#: Purpose:     Wintersys Agile Deployment Toolkit script (UpdateIPs.sh).
#: Author:      Peter Winter
#: Date:        16/12/2026
#: Version:     1.0
#:
#: Usage:       UpdateIPs.sh [options]
#:              UpdateIPs.sh [-h|--help]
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
if [ -r /home/homedir.dat ]; then
        HOME="$(cat /home/homedir.dat)"
        [ -r "${HOME}/utilities/config/Environment.sh" ] && . "${HOME}/utilities/config/Environment.sh"

if [ "${1}" = "-h" ] || [ "${1}" = "--help" ]
then
        "${GREP:-grep}" '^#:' "$0" | "${CUT:-cut}" -c 4-
        exit 0
fi

fi

ip="$(${HOME}/utilities/processing/GetIP.sh)"
public_ip="$(${HOME}/utilities/processing/GetPublicIP.sh)"
build_machine_ip="$(${HOME}/utilities/config/ExtractConfigValue.sh 'BUILDMACHINEIP')"

if [ "${ip}" = "" ] || [ "${public_ip}" = "" ] || [ "${build_machine_ip}" = "" ]
then
        exit
fi

${HOME}/services/datastore/config/wrapper/PutToDatastore.sh "config" "${ip}" "autoscalerips/" "local" "no"
${HOME}/services/datastore/config/wrapper/PutToDatastore.sh "config" "${public_ip}" "autoscalerpublicips/" "local" "no"
${HOME}/services/datastore/config/wrapper/PutToDatastore.sh "config" "${build_machine_ip}" "buildmachineip/" "local" "no"
