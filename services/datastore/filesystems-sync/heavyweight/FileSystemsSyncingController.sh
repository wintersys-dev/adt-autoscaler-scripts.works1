#!/bin/sh
#: Name:        FileSystemsSyncingController.sh
#: Purpose:     This script is the controller of our filesystems syncing process.
#: Author:      Peter Winter
#: Date:        16/12/2026
#: Version:     1.0
#:
#: Usage:       FileSystemsSyncingController.sh [options]
#:              FileSystemsSyncingController.sh [-h|--help]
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

execution_order="${1}"
target_directory="${2}"
bucket_type="${3}"

WEBSITE_URL="$(${HOME}/utilities/config/ExtractConfigValue.sh 'WEBSITEURL')"

if [ "$(${HOME}/services/datastore/config/wrapper/ListFromDatastore.sh "config" "INSTALLED_SUCCESSFULLY")" = "" ]
then
        exit
fi

historical="0"
if [ "$(${LS} ${HOME}/runtime/filesystem_sync/PREVIOUSEXECUTIONTIME:*)" = "" ]
then
        #We want to process historically if this is our first time (for example we are a brand new webserver booting up after a scaling event)
        historical="1"
else
        #if a webserver is offline for a while it might miss some updates so process historically
        previous="$(${LS} ${HOME}/runtime/filesystem_sync/PREVIOUSEXECUTIONTIME:* | ${AWK} -F':' '{print $NF}')"
        current="$(${DATE} +%s)"
        time_since_last_run="$((current - previous))"

        if [ "${time_since_last_run}" -gt "60" ]
        then
                historical="1"
        fi
        "${RM}" ${HOME}/runtime/filesystem_sync/PREVIOUSEXECUTIONTIME:*
fi

"${TOUCH}" ${HOME}/runtime/filesystem_sync/PREVIOUSEXECUTIONTIME:$("${DATE}" +%s)

#If a process has been running for a long time we don't want it blocking us
pids="`${PS} -A -o pid,cmd | ${GREP} "/filesystems-sync/"  | ${GREP} "${bucket_type}" | ${GREP} -v grep | ${AWK} '{print $1}'`"
for pid in ${pids}
do
        minutes="`${PS} -o etime -p ${pid} | ${TAIL} -n +2 | ${AWK} -F':' '{print $1}'`"
        if [ "${minutes}" != "" ]
        then
                if [ ${minutes} -gt 5 ]
                then
                        "${KILL}" -TERM ${pid}
                fi
        fi
done

if [ "`${LS} ${HOME}/runtime/filesystem_sync/DISABLE_EXECUTION-${bucket_type}:${execution_order} 2>/dev/null`" != "" ]
then
        "${FIND}"  ${HOME}/runtime/filesystem_sync/DISABLE_EXECUTION-${bucket_type}:${execution_order} -type f -mmin +5 -delete
fi

if [ "`${LS} ${HOME}/runtime/filesystem_sync/DISABLE_EXECUTION-${bucket_type}:* 2>/dev/null`" != "" ]
then
        exit
else
        "${TOUCH}" ${HOME}/runtime/filesystem_sync/DISABLE_EXECUTION-${bucket_type}:${execution_order}
fi

if [ ! -d ${HOME}/runtime/filesystem_sync/${bucket_type}/outgoing/additions ]
then
        "${MKDIR}" -p ${HOME}/runtime/filesystem_sync/${bucket_type}/outgoing/additions
fi

if [ ! -d ${HOME}/runtime/filesystem_sync/${bucket_type}/outgoing/deletions ]
then
        "${MKDIR}" -p ${HOME}/runtime/filesystem_sync/${bucket_type}/outgoing/deletions
fi

if [ ! -d ${HOME}/runtime/filesystem_sync/${bucket_type}/incoming/additions ]
then
        "${MKDIR}" -p ${HOME}/runtime/filesystem_sync/${bucket_type}/incoming/additions
fi

if [ ! -d ${HOME}/runtime/filesystem_sync/${bucket_type}/incoming/deletions ]
then
        "${MKDIR}" -p ${HOME}/runtime/filesystem_sync/${bucket_type}/incoming/deletions
fi

if [ ! -d ${HOME}/runtime/filesystem_sync/${bucket_type}/incoming//additions/processed ]
then
        "${MKDIR}" -p ${HOME}/runtime/filesystem_sync/${bucket_type}/incoming/additions/processed
fi

if [ ! -d ${HOME}/runtime/filesystem_sync/${bucket_type}/incoming/deletions/processed ]
then
        "${MKDIR}" -p ${HOME}/runtime/filesystem_sync/${bucket_type}/incoming/deletions/processed
fi

if [ ! -d ${HOME}/runtime/filesystem_sync/${bucket_type}/historical/incoming/additions/processed ]
then
        "${MKDIR}" -p ${HOME}/runtime/filesystem_sync/${bucket_type}/historical/incoming/additions/processed
fi

if [ ! -d ${HOME}/runtime/filesystem_sync/${bucket_type}/historical/incoming/deletions/processed ]
then
        "${MKDIR}" -p ${HOME}/runtime/filesystem_sync/${bucket_type}/historical/incoming/deletions/processed
fi

if [ ! -d ${HOME}/runtime/filesystem_sync/${bucket_type}/historical/incoming/additions/processed ]
then
        "${MKDIR}" -p ${HOME}/runtime/filesystem_sync/${bucket_type}/historical/incoming/additions/processed
fi

if [ ! -d ${HOME}/runtime/filesystem_sync/${bucket_type}/historical/incoming/deletions/processed ]
then
        "${MKDIR}" -p ${HOME}/runtime/filesystem_sync/${bucket_type}/historical/incoming/deletions/processed
fi

if [ ! -d ${HOME}/runtime/filesystem_sync/audit ]
then
        "${MKDIR}" -p ${HOME}/runtime/filesystem_sync/audit
fi

if [ "${historical}" = "1" ]
then
 #       sync_bucket="`/bin/echo ${WEBSITE_URL} | /bin/sed 's/\./-/g'`-sync-tunnel`/bin/echo ${target_directory} | /bin/sed 's:/:-:g'`"
        ${HOME}/services/datastore/operations/MountDatastore.sh "${bucket_type}" "distributed" "`${ECHO} ${target_directory} | ${SED} 's:/:-:g'`"
        if [ "`${HOSTNAME} | ${GREP} 'init-1$'`" != "" ]
        then
                ${HOME}/services/datastore/operations/DeleteFromDatastore.sh "${bucket_type}" "delete-all" "distributed" "`${ECHO} ${target_directory} | ${SED} 's:/:-:g'`"
        fi
        ${HOME}/services/datastore/filesystems-sync/heavyweight/ProcessIncomingHistoricalFilesystemUpdates.sh "${target_directory}" "${bucket_type}"
else
        ${HOME}/services/datastore/filesystems-sync/heavyweight/ProcessOutgoingFilesysystemUpdates.sh "${target_directory}" "${bucket_type}"
        ${HOME}/services/datastore/filesystems-sync/heavyweight/ProcessIncomingFilesystemUpdates.sh "${target_directory}" "${bucket_type}"
fi


${HOME}/services/datastore/filesystems-sync/heavyweight/HousekeepAdditionsSyncing.sh "${target_directory}" "${bucket_type}"
${HOME}/services/datastore/filesystems-sync/heavyweight/HousekeepDeletionsSyncing.sh "${target_directory}" "${bucket_type}"

if [ -f ${HOME}/runtime/filesystem_sync/DISABLE_EXECUTION-${bucket_type}:${execution_order} ]
then
        "${RM}" ${HOME}/runtime/filesystem_sync/DISABLE_EXECUTION-${bucket_type}:${execution_order}
fi
