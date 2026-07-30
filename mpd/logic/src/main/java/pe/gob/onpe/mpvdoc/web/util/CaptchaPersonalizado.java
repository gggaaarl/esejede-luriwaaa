/*
 * To change this license header, choose License Headers in Project Properties.
 * To change this template file, choose Tools | Templates
 * and open the template in the editor.
 */
package pe.gob.onpe.mpvdoc.web.util;

import com.octo.captcha.engine.image.ListImageCaptchaEngine;
import com.octo.captcha.component.image.backgroundgenerator.BackgroundGenerator;
import com.octo.captcha.component.image.backgroundgenerator.UniColorBackgroundGenerator;
import com.octo.captcha.component.image.backgroundgenerator.MultipleShapeBackgroundGenerator;
import com.octo.captcha.component.image.backgroundgenerator.FunkyBackgroundGenerator;
import com.octo.captcha.component.image.wordtoimage.WordToImage;
import com.octo.captcha.component.word.wordgenerator.WordGenerator;
import com.octo.captcha.component.word.wordgenerator.RandomWordGenerator;
import com.octo.captcha.component.image.wordtoimage.ComposedWordToImage;
import com.octo.captcha.image.ImageCaptchaFactory;
import com.octo.captcha.image.gimpy.GimpyFactory;
import com.octo.captcha.component.image.textpaster.TextPaster;
import com.octo.captcha.component.image.textpaster.RandomTextPaster;
import com.octo.captcha.component.image.fontgenerator.FontGenerator;
import com.octo.captcha.component.image.fontgenerator.RandomFontGenerator;
import com.octo.captcha.component.image.color.ColorGenerator;
import com.octo.captcha.component.image.color.RandomRangeColorGenerator;
import java.awt.Color;
import java.awt.Font;
import java.awt.geom.AffineTransform;
import java.util.Random;

/**
 * 
 * @Author : NLapa
 * @Fecha : 10/07/2017
 * @Objeto : Personalizar el diseño del captcha
 * @Modificaciones
 * @Fecha @Responsable @Descripción del Cambio
 * 
 */
public class CaptchaPersonalizado extends ListImageCaptchaEngine {
     protected void buildInitialFactories() {
          RandomWordGenerator randomWordGenerator = new RandomWordGenerator("ABCDEFGHIJKLMNOPQRSTUVWXYZ123456789");
          RandomRangeColorGenerator cgen = new RandomRangeColorGenerator(new int[] { 0, 100 }, new int[] { 0, 100 },
                    new int[] { 0, 100 });
          RandomTextPaster randomTextPaster = new RandomTextPaster(new Integer(5), new Integer(5),
                    (ColorGenerator) cgen, Boolean.valueOf(true));
          UniColorBackgroundGenerator uniColorBackgroundGenerator = new UniColorBackgroundGenerator(new Integer(400),
                    new Integer(200), new Color(204, 255, 255));
          Font[] fontsList = { new Font("Arial", 0, 35), new Font("Tahoma", 0, 35), new Font("Verdana", 0, 35) };
          RandomFontGenerator randomFontGenerator = new RandomFontGenerator(new Integer(120), new Integer(140),
                    fontsList);
          ComposedWordToImage composedWordToImage = new ComposedWordToImage((FontGenerator) randomFontGenerator,
                    (BackgroundGenerator) uniColorBackgroundGenerator, (TextPaster) randomTextPaster);
          addFactory((ImageCaptchaFactory) new GimpyFactory((WordGenerator) randomWordGenerator,
                    (WordToImage) composedWordToImage));
     }
}
