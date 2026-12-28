// SPDX-License-Identifier: BSD-2-Clause-Patent
#pragma once
#include <Uefi.h>
#include <Library/BaseLib.h>
#include <Library/BaseMemoryLib.h>
#include <Library/MemoryAllocationLib.h>
#include <Library/PrintLib.h>
#include <Library/UefiBootServicesTableLib.h>
#include <Library/UefiRuntimeServicesTableLib.h>
#include <Library/UefiLib.h>
typedef VOID (*T733_PROGRESS)(VOID *Context, CONST CHAR16 *Message);
EFI_STATUS T733RebootRecovery (BOOLEAN *Attempted, T733_PROGRESS Show, VOID *Context);
BOOLEAN T733UsbStart (VOID);
BOOLEAN T733UsbStop (VOID);
BOOLEAN T733UsbPoll (UINTN *Selected);
BOOLEAN T733UsbPending (VOID);
extern CHAR8 LastResult[80];
enum {Fyde, Twrp, Reboot};
