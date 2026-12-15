/* Experiment tool: print "pid ppid footprint_bytes rss_bytes name" for every
 * process, so a script can group footprint by process tree. macOS only. */
#include <libproc.h>
#include <stdio.h>
#include <stdlib.h>
#include <sys/proc_info.h>
#include <sys/resource.h>

int main(void) {
	int bytes = proc_listpids(PROC_ALL_PIDS, 0, NULL, 0);
	pid_t *pids = malloc(bytes);
	int n = proc_listpids(PROC_ALL_PIDS, 0, pids, bytes) / (int)sizeof(pid_t);
	char name[256];
	for (int i = 0; i < n; i++) {
		struct rusage_info_v4 ru;
		struct proc_bsdinfo bi;
		if (!pids[i] || proc_name(pids[i], name, sizeof name) <= 0)
			continue;
		if (proc_pid_rusage(pids[i], RUSAGE_INFO_V4, (rusage_info_t *)&ru) ||
		    proc_pidinfo(pids[i], PROC_PIDTBSDINFO, 0, &bi, sizeof bi) <= 0)
			continue;
		printf("%d %d %llu %llu %s\n", pids[i], bi.pbi_ppid, ru.ri_phys_footprint, ru.ri_resident_size, name);
	}
	return 0;
}
