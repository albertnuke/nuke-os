/* Probe access(2)-family syscalls; used to diagnose Rosetta emulation gaps. */
#define _GNU_SOURCE
#include <errno.h>
#include <fcntl.h>
#include <stdio.h>
#include <string.h>
#include <unistd.h>
#include <sys/syscall.h>
int main(void) {
  long r;
  errno = 0; r = syscall(SYS_access, "/", X_OK);                 printf("access        X_OK: %ld errno=%d %s\n", r, errno, strerror(errno));
  errno = 0; r = syscall(SYS_faccessat, AT_FDCWD, "/", X_OK);    printf("faccessat     X_OK: %ld errno=%d %s\n", r, errno, strerror(errno));
  errno = 0; r = syscall(439, AT_FDCWD, "/", X_OK, 0);           printf("faccessat2 f=0    : %ld errno=%d %s\n", r, errno, strerror(errno));
  errno = 0; r = syscall(439, AT_FDCWD, "/", X_OK, AT_EACCESS);  printf("faccessat2 EACCESS: %ld errno=%d %s\n", r, errno, strerror(errno));
  errno = 0; r = faccessat(AT_FDCWD, "/", X_OK, AT_EACCESS);     printf("glibc faccessat EA: %ld errno=%d %s\n", r, errno, strerror(errno));
  errno = 0; r = access("/", R_OK);                              printf("glibc access R_OK : %ld errno=%d %s\n", r, errno, strerror(errno));
  return 0;
}
