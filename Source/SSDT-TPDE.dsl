/*
 * SSDT-TPDE: polling mode for the Elan I2C trackpad (ELAN0501)
 * Acer Aspire V3-574TG, BIOS trackpad mode set to Advanced
 *
 * The original _CRS lists an I2C connection and an APIC interrupt (0x27).
 * That interrupt did not seem to reach the driver in macOS. This table
 * returns the same I2C connection without the interrupt, so VoodooI2C
 * falls back to polling. Other operating systems get the original _CRS.
 *
 * Needs this OpenCore patch (ACPI > Patch), which renames only TPDE's _CRS:
 *   TableSignature: DSDT    Count: 1
 *   Find:    1441045F435253080853424649112F0A2C8E1E0001000102
 *            0000010600801A06001500
 *   Replace: 14410458435253080853424649112F0A2C8E1E0001000102
 *            0000010600801A06001500
 *
 * The rename matches this laptop's firmware. Check your own DSDT before
 * using it on another model.
 */
DefinitionBlock ("", "SSDT", 2, "SHAH", "TPDE", 0x00000000)
{
    External (_SB_.PCI0.I2C0.TPDE, DeviceObj)
    External (_SB_.PCI0.I2C0.TPDE.XCRS, MethodObj)    // Original _CRS, renamed

    Scope (\_SB.PCI0.I2C0.TPDE)
    {
        Method (_CRS, 0, Serialized)  // _CRS: Current Resource Settings
        {
            Name (SBFB, ResourceTemplate ()
            {
                I2cSerialBusV2 (0x0015, ControllerInitiated, 0x00061A80,
                    AddressingMode7Bit, "\\_SB.PCI0.I2C0",
                    0x00, ResourceConsumer, , Exclusive,
                    )
            })

            If (_OSI ("Darwin"))
            {
                Return (SBFB)
            }

            Return (\_SB.PCI0.I2C0.TPDE.XCRS ())
        }
    }
}
