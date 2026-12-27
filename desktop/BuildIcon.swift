import AppKit
import Foundation
let target=URL(fileURLWithPath:CommandLine.arguments[1])
guard let icon=NSImage(contentsOfFile:CommandLine.arguments[2]) else { fatalError("Cannot load mark.svg") }
for base in [16,32,128,256,512] {
    for scale in [1,2] {
        let pixels=base*scale
        let buffer=NSBitmapImageRep(bitmapDataPlanes:nil,pixelsWide:pixels,pixelsHigh:pixels,bitsPerSample:8,samplesPerPixel:4,hasAlpha:true,isPlanar:false,colorSpaceName:.deviceRGB,bytesPerRow:0,bitsPerPixel:0)!
        buffer.size=NSSize(width:1024,height:1024)
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current=NSGraphicsContext(bitmapImageRep:buffer)!
        let box=NSBezierPath(roundedRect:NSRect(x:92,y:92,width:840,height:840),xRadius:183,yRadius:183)
        NSGradient(starting:NSColor(srgbRed:0.235,green:0.098,blue:0.108,alpha:1),ending:NSColor(srgbRed:0.065,green:0.066,blue:0.077,alpha:1))!.draw(in:box,angle:-90)
        NSColor(srgbRed:0.62,green:0.27,blue:0.22,alpha:1).setStroke()
        box.lineWidth=8;box.stroke()
        icon.draw(in:NSRect(x:232,y:203,width:560,height:638))
        NSGraphicsContext.restoreGraphicsState()
        try buffer.representation(using:.png,properties:[:])!.write(to:target.appendingPathComponent("icon_\(base)x\(base)"+(scale==2 ? "@2x" : "")+".png"))
    }
}
