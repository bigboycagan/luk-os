/*
 * The only program of a very small system that the start menu runs when Windows
 * is chosen. It asks the firmware to start Windows next, once, and restarts.
 *
 * Windows then starts as if there were no menu. Starting it from the menu
 * directly would change what the TPM measures, and BitLocker could ask for its
 * recovery key. See documentation/dual-boot.md.
 *
 * Tests give the directory with the firmware's variables as an argument. Then
 * nothing is mounted and the computer is not restarted.
 */

#include <errno.h>
#include <fcntl.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include <sys/mount.h>
#include <sys/reboot.h>
#include <sys/stat.h>
#include <unistd.h>

#define GLOBAL "8be4df61-93ca-11d2-aa0d-00e098032b8c"
#define VARIABLES "/sys/firmware/efi/efivars"

/* Each variable starts with four bytes of attributes. */
enum { ATTRIBUTES = 4 };

static ssize_t read_variable(const char *directory, const char *name, uint8_t *data, size_t size)
{
    char path[4096];
    snprintf(path, sizeof path, "%s/%s-" GLOBAL, directory, name);
    int file = open(path, O_RDONLY | O_CLOEXEC);
    if (file < 0)
        return -1;
    ssize_t length = read(file, data, size);
    close(file);
    return length;
}

/* An entry is its attributes, the length of a path, and then its name in UTF-16. */
static int is_windows(const uint8_t *entry, ssize_t length)
{
    static const char name[] = "Windows Boot Manager";
    const ssize_t start = ATTRIBUTES + 4 + 2;

    if (length < start + 2 * (ssize_t)sizeof name)
        return 0;
    for (size_t i = 0; i < sizeof name; i++)
        if (entry[start + 2 * i] != (uint8_t)name[i] || entry[start + 2 * i + 1] != 0)
            return 0;
    return 1;
}

static int choose_windows(const char *directory)
{
    uint8_t order[ATTRIBUTES + 512];
    ssize_t length = read_variable(directory, "BootOrder", order, sizeof order);

    for (ssize_t i = ATTRIBUTES; i + 1 < length; i += 2) {
        char name[16];
        uint8_t entry[4096];
        snprintf(name, sizeof name, "Boot%04X", (unsigned)(order[i] | order[i + 1] << 8));
        if (!is_windows(entry, read_variable(directory, name, entry, sizeof entry)))
            continue;

        /* Kept without power, and visible to the firmware and to the system. */
        const uint8_t next[] = {7, 0, 0, 0, order[i], order[i + 1]};
        char path[4096];
        snprintf(path, sizeof path, "%s/BootNext-" GLOBAL, directory);
        int file = open(path, O_WRONLY | O_CREAT | O_CLOEXEC, 0644);
        if (file < 0)
            return -1;
        ssize_t written = write(file, next, sizeof next);
        int error = errno;
        close(file);
        errno = error;
        return written == sizeof next ? 0 : -1;
    }
    errno = ENOENT;
    return -1;
}

int main(int count, char **arguments)
{
    if (count == 2 && getpid() != 1) {
        if (choose_windows(arguments[1]) == 0)
            return 0;
        perror("start-windows");
        return 1;
    }
    if (getpid() != 1) {
        fprintf(stderr, "usage: start-windows DIRECTORY\n");
        return 2;
    }

    mkdir("/sys", 0755);
    if (mount("sysfs", "/sys", "sysfs", 0, NULL) != 0 ||
        mount("efivarfs", VARIABLES, "efivarfs", 0, NULL) != 0 ||
        choose_windows(VARIABLES) != 0) {
        printf("\nWindows could not be started from here: %s.\n"
               "Open the boot menu of the computer, often with F12, and choose Windows Boot Manager.\n"
               "The computer restarts in 20 seconds.\n",
               strerror(errno));
        fflush(stdout);
        sleep(20);
    }
    reboot(RB_AUTOBOOT);
    pause();
}
