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

export VULTR_API_KEY="$(${LS} ${HOME}/.config/VULTRAPIKEY:* | ${AWK} -F':' '{print $NF}')"
label="$(${HOME}/utilities/config/ExtractConfigValues.sh "DATABASEDBaaSINSTALLATIONTYPE" "stripped" | ${AWK} '{print $10}')"
databaseids="$(${VULTR} database list -o json | ${JQ} -r '.databases[] | select (.label == "'${label}'").id')"
selected_databaseid=""

DB_IDENTIFIER="$(${HOME}/utilities/config/ExtractConfigValue.sh 'DBIDENTIFIER')"
for databaseid in ${databaseids}
do
        if [ "$(${VULTR} database get ${databaseid} -o json | ${JQ} -r '.database | select (.host | contains ("'${DB_IDENTIFIER}'")).id')" != "" ]
        then
                selected_databaseid="${databaseid}"
        fi
        if [ "${selected_databaseid}" = "" ]
        then
                if [ "$(${VULTR} database get ${databaseid} -o json | ${JQ} -r '.database | select (.public_host | contains ("'${DB_IDENTIFIER}'")).id')" != "" ]
                then
                        selected_databaseid="${databaseid}"
                fi
        fi
done

webserver_ips="$(${HOME}/services/server/GetServerPublicIPAddresses.sh "ws-${REGION}-${BUILD_IDENTIFIER}")"
database_ips="$(${HOME}/services/server/GetServerPublicIPAddresses.sh "db-${REGION}-${BUILD_IDENTIFIER}")"
ipaddresses="${webserver_ips} ${database_ips} "
ipaddresses="$(${ECHO} "${ipaddresses}" | ${SED} -e 's/  / /g' -e "s# #/32,#")"

if [ "${multi_region_ips}" != "" ]
then
        for ip in ${multi_region_ips}
        do
                ipaddresses="${ipaddresses}${ip}/32,"
        done
fi

db_vpc_id="$(${HOME}/utilities/config/ExtractConfigValues.sh "DATABASEDBaaSINSTALLATIONTYPE" "stripped" | ${AWK} '{print $11}')"
db_subnet="$(${VULTR} vpc list -o json | ${JQ} -r '.vpcs[] | select (.id == "'${db_vpc_id}'").v4_subnet')/20 "
ip_addresses="${ipaddresses}${db_subnet}"

if [ "${selected_databaseid}" != "" ]
then
        "${VULTR}" database update ${selected_databaseid} --trusted-ips="${ipaddresses}"
fi

"${ECHO}" "${ipaddresses}" > ${HOME}/runtime/dbaas_allowed_ips/ip_list.dat
