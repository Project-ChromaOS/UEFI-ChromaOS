// SPDX-License-Identifier: BSD-2-Clause-Patent
#include "Boot.h"
#include <Guid/Fdt.h>
#include <Library/DevicePathLib.h>
#include <Protocol/LoadedImage.h>
#include <Protocol/BlockIo.h>
#include <Protocol/SimpleFileSystem.h>

CHAR8 LastResult[80] = "T733 LAST MENU\n";
STATIC CONST CHAR8 *Stage;
STATIC CONST CHAR16 *Names[] = {L"FydeOS", L"TWRP", L"Reboot"};

STATIC VOID
Show (VOID *Context, CONST CHAR16 *Message)
{
  Print (L"%s\r\n", Message);
}

STATIC EFI_STATUS
ReadFile (EFI_FILE_PROTOCOL *Root, CHAR16 *Path, VOID *Buffer, UINTN *Size)
{
  EFI_FILE_PROTOCOL *File;
  EFI_STATUS Status = Root->Open (Root, &File, Path, EFI_FILE_MODE_READ, 0);
  if (!EFI_ERROR (Status)) {
    UINTN Limit = *Size;
    Status = File->Read (File, Size, Buffer);
    File->Close (File);
    if (!EFI_ERROR (Status) && (*Size == 0 || *Size >= Limit)) {
      Status = EFI_BAD_BUFFER_SIZE;
    }
  }
  return Status;
}

STATIC EFI_STATUS
BootLinux (EFI_HANDLE Parent)
{
  EFI_HANDLE *Handles, Kernel, Disk = NULL;
  EFI_SIMPLE_FILE_SYSTEM_PROTOCOL *Fs;
  EFI_FILE_PROTOCOL *Root;
  EFI_LOADED_IMAGE_PROTOCOL *Loaded;
  EFI_DEVICE_PATH_PROTOCOL *Path;
  CHAR8 Args[1536];
  CHAR16 Options[1700];
  UINTN Count, Size;
  VOID *Old = NULL;
  UINT32 *Fdt;
  EFI_STATUS Status;

  Stage = "RAMDISK";
  Status = gBS->LocateHandleBuffer (ByProtocol, &gEfiSimpleFileSystemProtocolGuid, NULL, &Count, &Handles);
  if (EFI_ERROR (Status)) return Status;
  for (UINTN I = 0; I < Count; I++) {
    Path = DevicePathFromHandle (Handles[I]);
    if (Path == NULL || DevicePathType (Path) != MEDIA_DEVICE_PATH ||
        DevicePathSubType (Path) != MEDIA_RAM_DISK_DP) continue;
    if (EFI_ERROR (gBS->HandleProtocol (Handles[I], &gEfiSimpleFileSystemProtocolGuid, (VOID **)&Fs)) ||
        EFI_ERROR (Fs->OpenVolume (Fs, &Root))) continue;
    Size = sizeof (Args);
    if (!EFI_ERROR (ReadFile (Root, L"\\fydeos\\cmdline.txt", Args, &Size))) {
      Disk = Handles[I];
      break;
    }
    Root->Close (Root);
  }
  FreePool (Handles);
  if (Disk == NULL) return EFI_NOT_FOUND;
  Args[Size] = 0;
  while (Size && (Args[Size-1] == '\r' || Args[Size-1] == '\n')) Args[--Size] = 0;
  UnicodeSPrint (Options, sizeof (Options), L"initrd=\\fydeos\\initrd-chroma.img %a", Args);
  Stage = "DTB";
  Size = 1024 * 1024;
  Fdt = AllocatePool (Size);
  if (Fdt == NULL) {
    Root->Close (Root);
    return EFI_OUT_OF_RESOURCES;
  }
  Status = ReadFile (Root, L"\\fydeos\\sm7325-samsung-gts7fewifi.dtb", Fdt, &Size);
  Root->Close (Root);
  if (EFI_ERROR (Status)) goto Done;
  if (Size < 40 || SwapBytes32 (Fdt[0]) != 0xd00dfeed || SwapBytes32 (Fdt[1]) != Size) {
    Status = EFI_COMPROMISED_DATA;
    goto Done;
  }
  Stage = "IMAGE";
  Path = FileDevicePath (Disk, L"\\fydeos\\Image");
  if (Path == NULL) {
    Status = EFI_OUT_OF_RESOURCES;
    goto Done;
  }
  Status = gBS->LoadImage (FALSE, Parent, Path, NULL, 0, &Kernel);
  FreePool (Path);
  if (EFI_ERROR (Status)) goto Done;
  Status = gBS->HandleProtocol (Kernel, &gEfiLoadedImageProtocolGuid, (VOID **)&Loaded);
  if (!EFI_ERROR (Status)) {
    Loaded->LoadOptions = Options;
    Loaded->LoadOptionsSize = (UINT32)StrSize (Options);
    Stage = "FDT_TABLE";
    EfiGetSystemConfigurationTable (&gFdtTableGuid, &Old);
    Status = gBS->InstallConfigurationTable (&gFdtTableGuid, Fdt);
  }
  if (EFI_ERROR (Status)) {
    gBS->UnloadImage (Kernel);
    goto Done;
  }
  Stage = "START";
  Print (L"Starting FydeOS...\r\n");
  Status = gBS->StartImage (Kernel, NULL, NULL);
  if (EFI_ERROR (gBS->InstallConfigurationTable (&gFdtTableGuid, Old))) return Status;
Done:
  FreePool (Fdt);
  return Status;
}

EFI_STATUS EFIAPI
UefiMain (EFI_HANDLE Parent, EFI_SYSTEM_TABLE *Table)
{
  BOOLEAN Attempted = FALSE;
  BOOLEAN Stopped;
  UINTN Default = CHROMA_AUTOBOOT ? Fyde : Twrp;
  UINTN Selected = Default;
  UINTN Timeout = CHROMA_AUTOBOOT ? 10000 : 60000;
  EFI_INPUT_KEY Key;
  EFI_STATUS Status;
  EFI_GUID PayloadGuid = {0x71a8180b,0xb15b,0x470a,{0x91,0x88,0x8c,0xd4,0xa8,0x04,0x44,0x16}};
  CHAR16 *Payload;
  EFI_HANDLE *Handles;
  UINTN Count;
  // Bind the UFS partition drivers and the newly created FAT RAM disk.
  for (UINTN Pass = 0; Pass < 2; Pass++) {
    if (!EFI_ERROR (gBS->LocateHandleBuffer (ByProtocol, &gEfiBlockIoProtocolGuid, NULL, &Count, &Handles))) {
      for (UINTN I = 0; I < Count; I++) {
        gBS->ConnectController (Handles[I], NULL, NULL, TRUE);
      }
      FreePool (Handles);
    }
  }
  if (!EFI_ERROR (gBS->LocateProtocol (&PayloadGuid, NULL, (VOID **)&Payload))) {
    AsciiSPrint (LastResult, sizeof (LastResult) - 1, "T733 LAST %s", Payload);
    AsciiStrCatS (LastResult, sizeof (LastResult), "\n");
  }
  gBS->SetWatchdogTimer (0, 0, 0, NULL);
  Print (L"\r\nSM-T733  ChromaBoot\r\nVolume: select   Power: boot\r\nIdle: %s after %u s\r\n", Names[Default], (UINT32)(Timeout / 1000));
  for (;;) {
#if T733_USB_MENU
    Print (L"USB %s\r\n> %s\r\n", T733UsbStart () ? L"ready" : L"unavailable", Names[Selected]);
    while (!T733UsbPoll (&Selected)) {
      if (T733UsbPending ()) {
        gBS->Stall (1000);
        continue;
      }
#else
    Print (L"> %s\r\n", Names[Selected]);
    for (;;) {
#endif
      if (gST->ConIn && !EFI_ERROR (gST->ConIn->ReadKeyStroke (gST->ConIn, &Key))) {
        if (Key.ScanCode == SCAN_UP || Key.ScanCode == SCAN_DOWN) {
          Selected = (Selected + (Key.ScanCode == SCAN_UP ? 2 : 1)) % 3;
          Timeout = 0;
          Print (L"> %s\r\n", Names[Selected]);
        } else if (Key.ScanCode == 0x80 || Key.ScanCode == 0x102 || Key.ScanCode == SCAN_RIGHT || Key.UnicodeChar == L'\r') {
          break;
        }
      }
      gBS->Stall (1000);
      if (Timeout && --Timeout == 0) {
        Selected = Default;
        break;
      }
    }
    Timeout = 0;
    Status = EFI_DEVICE_ERROR;
#if T733_USB_MENU
    Stage = "USB_STOP";
    Stopped = T733UsbStop ();
#else
    Stopped = TRUE;
#endif
    // Linux needs quiescent DMA. A cold reset can proceed even if the
    // controller was unable to complete shutdown after a disconnect.
    if (Selected == Reboot) {
      Stage = "RESET";
      gRT->ResetSystem (EfiResetCold, EFI_SUCCESS, 0, NULL);
    } else if (Selected == Twrp) {
      Stage = "TWRP";
      Status = T733RebootRecovery (&Attempted, Show, NULL);
    } else if (Stopped) {
      Status = BootLinux (Parent);
      Default = Selected = Twrp;
      Timeout = 60000;
    }
    AsciiSPrint (LastResult, sizeof (LastResult), "T733 LAST %a %r\n", Stage, Status);
    Print (L"%a\r\n", LastResult);
  }
}
