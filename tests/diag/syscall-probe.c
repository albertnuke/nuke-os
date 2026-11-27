/* Report which modern x86_64 syscalls the emulator implements (ENOSYS = missing).
   Arguments are deliberately invalid: anything other than ENOSYS means "present". */
#define _GNU_SOURCE
#include <errno.h>
#include <stdio.h>
#include <unistd.h>
#include <sys/syscall.h>
struct { long nr; const char *name; } t[] = {
  {332,"statx"},{435,"clone3"},{436,"close_range"},{437,"openat2"},{438,"pidfd_getfd"},
  {439,"faccessat2"},{441,"epoll_pwait2"},{442,"mount_setattr"},{444,"landlock_create_ruleset"},
  {447,"memfd_secret"},{449,"futex_waitv"},{434,"pidfd_open"},{424,"pidfd_send_signal"},
  {334,"rseq"},{318,"getrandom"},{319,"memfd_create"},{326,"copy_file_range"},
  {316,"renameat2"},{425,"io_uring_setup"},{428,"open_tree"},{429,"move_mount"},
  {430,"fsopen"},{322,"execveat"},{327,"preadv2"},{453,"map_shadow_stack"},{457,"statmount"},
};
int main(void) {
  for (unsigned i = 0; i < sizeof t / sizeof *t; i++) {
    errno = 0; syscall(t[i].nr, -1L, 0L, 0L, 0L, 0L, 0L);
    printf("%-24s %s\n", t[i].name, errno == ENOSYS ? "MISSING (ENOSYS)" : "present");
  }
  return 0;
}
