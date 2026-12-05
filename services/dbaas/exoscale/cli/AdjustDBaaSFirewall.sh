#!/bin/sh
#: Name:        AdjustDBaaSFirewall.sh
#: Purpose:     Wintersys Agile Deployment Toolkit script (AdjustDBaaSFirewall.sh).
#: Author:      Peter Winter
#: Date:        16/12/2026
#: Version:     1.0
#:
#: Usage:       AdjustDBaaSFirewall.sh [options]
#:              AdjustDBaaSFirewall.sh [-h|--help]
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

ip_to_delete="${1}"

BUILD_IDENTIFIER="$(${HOME}/utilities/config/ExtractConfigValue.sh 'BUILDIDENTIFIER')"
REGION="$(${HOME}/utilities/config/ExtractConfigValue.sh 'REGION')"
CLOUDHOST="$(${HOME}/utilities/config/ExtractConfigValue.sh 'CLOUDHOST')"
MULTI_REGION="$(${HOME}/utilities/config/ExtractConfigValue.sh 'MULTIREGION')"
PRIMARY_REGION="$(${HOME}/utilities/config/ExtractConfigValue.sh 'PRIMARYREGION')"
WEBSITE_URL="$(${HOME}/utilities/config/ExtractConfigValue.sh 'WEBSITEURL')"
VPC_IP_RANGE="$(${HOME}/utilities/config/ExtractConfigValue.sh 'VPCIPRANGE')"

multi_region_ips=""

if [ ! -d ${HOME}/runtime/dbaas_allowed_ips ]
then
        "${MKDIR}" -p ${HOME}/runtime/dbaas_allowed_ips
fi

if [ "${MULTI_REGION}" = "1" ] && [ "${PRIMARY_REGION}" != "1" ]
then
        multi_region_bucket="$(${ECHO} ${WEBSITE_URL} | ${SED} 's/\./-/g')-multi-region"
        multi_region_ips="$(${HOME}/services/datastore/operations/ListFromDatastore.sh "multi-region" "dbaas_ips/*" | ${AWK} -F'/' '{print $NF}')"

        "${TOUCH}" ${HOME}/runtime/dbaas_allowed_ips/ip_list.dat

        modified="no"
        for ip in ${multi_region_ips}
        do
                if [ "$(${GREP} ${ip} ${HOME}/runtime/dbaas_allowed_ips/ip_list.dat)" = "" ]
                then
                        "${ECHO}" "${ip}" >> ${HOME}/runtime/dbaas_allowed_ips/ip_list.dat
                        modified="yes"
                fi
                for ip in $("${CAT}" ${HOME}/runtime/dbaas_allowed_ips/ip_list.dat)
                do
                        if [ "$(${ECHO} ${multi_region_ips} | ${GREP} ${ip})" = "" ]
                        then
                                "${SED}" -i "#${ip}#d"  ${HOME}/runtime/dbaas_allowed_ips/ip_list.dat
                                modified="yes"
                        fi
                done
        done

        if [ "${modified}" = "no" ]
        then
                exit
        fi
fi

dbaas="$(${HOME}/utilities/config/ExtractConfigValues.sh "DATABASEDBaaSINSTALLATIONTYPE" "stripped")"
build_identifier="$(${HOME}/utilities/config/ExtractConfigValue.sh 'BUILDIDENTIFIER')"
zone="$(${ECHO} ${dbaas} | ${AWK} '{print $4}')"
database_name="$(${ECHO} ${dbaas} | ${AWK} '{print $6}')"

webserver_ips="$(${HOME}/services/server/GetServerPublicIPAddresses.sh "ws-${zone}-${build_identifier}")"
database_ips="$(${HOME}/services/server/GetServerPublicIPAddresses.sh "db-${zone}-${build_identifier}")"
ipaddresses="${webserver_ips} ${database_ips} "
ipaddresses="$(${ECHO} ${ipaddresses} | ${SED} 's/  / /g' | "${TR}" ' ' ',' | "${SED}" 's/,$//g')"

if [ "${multi_region_ips}" != "" ]
then
        for ip in ${multi_region_ips}
        do
                ipaddresses="${ipaddresses} ${ip}"
        done
        ipaddresses="$(${ECHO} ${ipaddresses} | ${SED} 's/ /,/g' | "${SORT}" -u)"
fi

ipaddresses="${ipaddresses} ${VPC_IP_RANGE}"

if [ "$(${ECHO} ${dbaas} | ${GREP} ' pg ')" != "" ]
then
        "${YES}" | "${EXO}" dbaas update -z ${zone}  ${database_name} --pg-ip-filter=${ipaddresses}
elif [ "$(${ECHO} ${dbaas} | ${GREP} ' mysql ')" != "" ]
then
        "${YES}" | "${EXO}" dbaas update -z ${zone}  ${database_name} --mysql-ip-filter=${ipaddresses}
fi

"${ECHO}" "${ipaddresses}" > ${HOME}/runtime/dbaas_allowed_ips/ip_list.dat
