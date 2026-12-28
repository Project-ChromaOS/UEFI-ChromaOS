#ifndef T733_UFS_DISPATCH_H_
#define T733_UFS_DISPATCH_H_

#define T733_UFS_DISPATCH_GUID \
  { 0x92124B17, 0x7456, 0x4B4B, { 0x8A, 0x27, 0x12, 0xD9, 0x59, 0xF3, 0x86, 0x72 } }

#define T733_UFS_SELECTED       1
#define T733_UFS_LOAD_COMPLETE  2
#define T733_UFS_STARTING       3
#define T733_UFS_START_COMPLETE 4

// T733_UFS_DISPATCH retains the original dispatcher's UFSDxe results after
// StartImage returns. RecoveryPayloadDxe reads this protocol without changing it.
typedef struct {
  UINT32      Phase;
  EFI_STATUS  LoadStatus;
  EFI_STATUS  StartStatus;
  UINT32      BootMagic;    // Shared IMEM values captured before UFSDxe starts.
  UINT32      BootVersion;
  UINT32      BootDevice;
} T733_UFS_DISPATCH;

#endif
