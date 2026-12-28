import XCTest
@testable import Echo

final class SantaProjectionTests: XCTestCase {
    func testInverseAndInsetsAcrossDeviceClasses() throws {
        for (w,h) in [(320,568),(375,812),(390,844),(430,932),(744,1133),(1024,1366),(1366,1024),(504,820)] {
            let insets=UIEdgeInsets(top:94,left:0,bottom:36,right:0)
            let camera=FlightProjection(CGSize(width:w,height:h),insets:insets)
            XCTAssertGreaterThanOrEqual(camera.frame.minY,93.999)
            XCTAssertNil(camera.point(CGPoint(x:100,y:15),tracking:false))
            XCTAssertEqual(camera.point(CGPoint(x:-500,y:1800),tracking:true),Vec2(x:52,y:52))
            for city in City.all {
                for p in [city.arrival] + city.houses.map(\.position) + city.landmarks.map(\.position) {
                    let s=CGPoint(x:camera.frame.minX+p.x*camera.frame.width/1000,y:camera.frame.maxY-p.y*camera.frame.height/1500)
                    let result=try XCTUnwrap(camera.point(s,tracking:false))
                    XCTAssertLessThan(p.distance(to:result),0.001)
                }
            }
        }
    }

    @MainActor
    func testRequiredSpritesAndNoOldAssets() {
        for i in 1...30 {
            XCTAssertNotNil(UIImage(named:String(format:"city%02da",i)))
        }
        for name in ["deer","frostDeer","past","sleigh","watchface","village","parcel","heli","plane","jet","float"] {
            XCTAssertNotNil(UIImage(named:name),name)
        }
        XCTAssertNil(UIImage(named:"Asteroid"))
    }
}
