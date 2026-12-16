//
//  DCChannel.m
//  Discord Classic
//
//  Created by Julian Triveri on 3/12/18.
//  Copyright (c) 2018 Julian Triveri. All rights reserved.
//

#import "DCChannel.h"
#import "DCServerCommunicator.h"
#import "DCTools.h"
#import "NSString+Emojize.h"

@interface DCChannel()

@property NSURLConnection *connection;

@end

@implementation DCChannel
@synthesize users;

static dispatch_queue_t channel_event_queue;
- (dispatch_queue_t)get_channel_event_queue {
	static dispatch_once_t onceToken;
	dispatch_once(&onceToken, ^{
		channel_event_queue = dispatch_queue_create([@"Discord::API::Channel::Event" UTF8String], DISPATCH_QUEUE_CONCURRENT);
	});
	return channel_event_queue;
}

static dispatch_queue_t channel_send_queue;
- (dispatch_queue_t)get_channel_send_queue {
	static dispatch_once_t onceToken;
	dispatch_once(&onceToken, ^{
		channel_send_queue = dispatch_queue_create([@"Discord::API::Channel::Send" UTF8String], DISPATCH_QUEUE_SERIAL);
	});
	return channel_send_queue;
}

-(NSString *)description{
	return [NSString stringWithFormat:@"[Channel] Snowflake: %@, Type: %i, Read: %d, Name: %@", self.snowflake, self.type, self.unread, self.name];
}

-(void)checkIfRead{
    dispatch_async(dispatch_get_main_queue(), ^{
    @try {
        self.unread = (!self.muted && self.lastReadMessageId != (id)NSNull.null && [self.lastReadMessageId isKindOfClass:[NSString class]] && ![self.lastReadMessageId    isEqualToString:self.lastMessageId]);
        [self.parentGuild checkIfRead];
    } @catch(NSException* e) {}
	});
}



- (void)sendMessage:(NSString*)message {
	[self sendMessage:message completion:nil];
}

- (void)sendMessage:(NSString*)message completion:(DCChannelMessageCompletion)completion {
	NSString *trimmedMessage = [message stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
	if (trimmedMessage.length == 0) {
		if (completion) dispatch_async(dispatch_get_main_queue(), ^{ completion(NO, @"A mensagem está vazia."); });
		return;
	}

	NSString *token = DCServerCommunicator.sharedInstance.token;
	if (token.length == 0 || self.snowflake.length == 0) {
		if (completion) dispatch_async(dispatch_get_main_queue(), ^{ completion(NO, @"Conecte-se novamente antes de enviar."); });
		return;
	}

	NSString *content = [message emojizedString];
	NSError *serializationError = nil;
	NSData *body = [NSJSONSerialization dataWithJSONObject:@{@"content": content} options:0 error:&serializationError];
	if (!body) {
		NSString *errorText = serializationError.localizedDescription ?: @"Não foi possível preparar a mensagem.";
		if (completion) dispatch_async(dispatch_get_main_queue(), ^{ completion(NO, errorText); });
		return;
	}

	dispatch_async([self get_channel_send_queue], ^{
		NSURL* channelURL = [NSURL URLWithString: [NSString stringWithFormat:@"https://discord.com/api/v9/channels/%@/messages", self.snowflake]];
		NSMutableURLRequest *urlRequest=[NSMutableURLRequest requestWithURL:channelURL cachePolicy:NSURLRequestReloadIgnoringLocalCacheData timeoutInterval:10];
		[urlRequest setValue:@"no-store" forHTTPHeaderField:@"Cache-Control"];
		[urlRequest setHTTPMethod:@"POST"];
		[urlRequest setHTTPBody:body];
		[urlRequest addValue:token forHTTPHeaderField:@"Authorization"];
		[urlRequest addValue:@"application/json" forHTTPHeaderField:@"Content-Type"];
		NSError *requestError = nil;
		NSHTTPURLResponse *responseCode = nil;
	        dispatch_sync(dispatch_get_main_queue(), ^{
	            [UIApplication sharedApplication].networkActivityIndicatorVisible = YES;
	        });
		NSData *responseData = [NSURLConnection sendSynchronousRequest:urlRequest returningResponse:&responseCode error:&requestError];
		NSString *failureMessage = nil;
		if (requestError) {
			failureMessage = requestError.localizedDescription ?: @"Falha de conexão ao enviar a mensagem.";
		} else if (responseCode.statusCode < 200 || responseCode.statusCode >= 300) {
			NSDictionary *errorJSON = nil;
			if (responseData.length > 0) {
				id parsed = [NSJSONSerialization JSONObjectWithData:responseData options:0 error:nil];
				if ([parsed isKindOfClass:[NSDictionary class]]) errorJSON = parsed;
			}
			NSString *serverMessage = [errorJSON[@"message"] isKindOfClass:[NSString class]] ? errorJSON[@"message"] : nil;
			failureMessage = serverMessage.length ? serverMessage : [NSString stringWithFormat:@"O servidor recusou a mensagem (HTTP %ld).", (long)responseCode.statusCode];
		}
	        dispatch_sync(dispatch_get_main_queue(), ^{
	        if ([UIApplication sharedApplication].networkActivityIndicatorVisible > 0)
	            [UIApplication sharedApplication].networkActivityIndicatorVisible--;
        else if ([UIApplication sharedApplication].networkActivityIndicatorVisible < 0)
	            [UIApplication sharedApplication].networkActivityIndicatorVisible = 0;
	        });
		if (completion) {
			dispatch_async(dispatch_get_main_queue(), ^{
				completion(failureMessage == nil, failureMessage);
			});
		}
	});
}



- (void)sendImage:(UIImage*)image mimeType:(NSString*)type {
    dispatch_async(dispatch_get_main_queue(), ^{
        [UIApplication sharedApplication].networkActivityIndicatorVisible++;
    });
    NSURL* channelURL = [NSURL URLWithString: [NSString stringWithFormat:@"https://discord.com/api/v9/channels/%@/messages", self.snowflake]];
    
    NSMutableURLRequest *urlRequest=[NSMutableURLRequest requestWithURL:channelURL cachePolicy:NSURLRequestReloadIgnoringLocalCacheData timeoutInterval:30];
    [urlRequest setValue:@"no-store" forHTTPHeaderField:@"Cache-Control"];
    
    [urlRequest setHTTPMethod:@"POST"];
    
    NSString *boundary = @"---------------------------14737809831466499882746641449";
    
    NSString *contentType = [NSString stringWithFormat:@"multipart/form-data; boundary=%@", boundary];
    [urlRequest addValue:contentType forHTTPHeaderField: @"Content-Type"];
    [urlRequest addValue:DCServerCommunicator.sharedInstance.token forHTTPHeaderField:@"Authorization"];
    
    NSMutableData *postbody = NSMutableData.new;
    [postbody appendData:[[NSString stringWithFormat:@"\r\n--%@\r\n", boundary] dataUsingEncoding:NSUTF8StringEncoding]];
    NSString *extension = [type substringFromIndex:6];
    [postbody appendData:[[NSString stringWithFormat:@"Content-Disposition: form-data; name=\"file\"; filename=\"upload.%@\"\r\n", extension] dataUsingEncoding:NSUTF8StringEncoding]];
    if ([type isEqualToString:@"image/jpeg"]) {
        [postbody appendData:[@"Content-Type: image/jpeg\r\n\r\n" dataUsingEncoding:NSUTF8StringEncoding]];
        [postbody appendData:[NSData dataWithData:UIImageJPEGRepresentation(image, 80)]];
    } else if ([type isEqualToString:@"image/png"]){
        [postbody appendData:[@"Content-Type: image/png\r\n\r\n" dataUsingEncoding:NSUTF8StringEncoding]];
        [postbody appendData:[NSData dataWithData:UIImagePNGRepresentation(image)]];
    }
    [postbody appendData:[[NSString stringWithFormat:@"\r\n--%@\r\n", boundary] dataUsingEncoding:NSUTF8StringEncoding]];
    [postbody appendData:[@"Content-Disposition: form-data; name=\"content\"\r\n\r\n " dataUsingEncoding:NSUTF8StringEncoding]];
    [postbody appendData:[[NSString stringWithFormat:@"\r\n--%@--", boundary] dataUsingEncoding:NSUTF8StringEncoding]];
    
    [urlRequest setHTTPBody:postbody];
		
    
    dispatch_async([self get_channel_send_queue], ^{
        NSError *error = nil;
		NSHTTPURLResponse *responseCode = nil;
        
        [DCTools checkData:[NSURLConnection sendSynchronousRequest:urlRequest returningResponse:&responseCode error:&error] withError:error];
        dispatch_sync(dispatch_get_main_queue(), ^{
        if ([UIApplication sharedApplication].networkActivityIndicatorVisible > 0)
            [UIApplication sharedApplication].networkActivityIndicatorVisible--;
        else if ([UIApplication sharedApplication].networkActivityIndicatorVisible < 0)
            [UIApplication sharedApplication].networkActivityIndicatorVisible = 0;
        });
	});
}

- (void)sendData:(NSData*)data mimeType:(NSString*)type {
    dispatch_async(dispatch_get_main_queue(), ^{
        [UIApplication sharedApplication].networkActivityIndicatorVisible++;
    });
    NSURL* channelURL = [NSURL URLWithString: [NSString stringWithFormat:@"https://discord.com/api/v9/channels/%@/messages", self.snowflake]];
    
    NSMutableURLRequest *urlRequest=[NSMutableURLRequest requestWithURL:channelURL cachePolicy:NSURLRequestReloadIgnoringLocalCacheData timeoutInterval:30];
    [urlRequest setValue:@"no-store" forHTTPHeaderField:@"Cache-Control"];
    
    [urlRequest setHTTPMethod:@"POST"];
    
    NSString *boundary = @"---------------------------14737809831466499882746641449";
    
    NSString *contentType = [NSString stringWithFormat:@"multipart/form-data; boundary=%@", boundary];
    [urlRequest addValue:contentType forHTTPHeaderField: @"Content-Type"];
    [urlRequest addValue:DCServerCommunicator.sharedInstance.token forHTTPHeaderField:@"Authorization"];
    
    NSMutableData *postbody = NSMutableData.new;
    [postbody appendData:[[NSString stringWithFormat:@"\r\n--%@\r\n", boundary] dataUsingEncoding:NSUTF8StringEncoding]];
    NSString *extension = [type componentsSeparatedByString:@"/"][1];
    [postbody appendData:[[NSString stringWithFormat:@"Content-Disposition: form-data; name=\"file\"; filename=\"upload.%@\"\r\n", extension] dataUsingEncoding:NSUTF8StringEncoding]];
    
    [postbody appendData:[[NSString stringWithFormat:@"Content-Type: %@\r\n\r\n", type] dataUsingEncoding:NSUTF8StringEncoding]];
    [postbody appendData:data];
    
    [postbody appendData:[[NSString stringWithFormat:@"\r\n--%@\r\n", boundary] dataUsingEncoding:NSUTF8StringEncoding]];
    [postbody appendData:[@"Content-Disposition: form-data; name=\"content\"\r\n\r\n " dataUsingEncoding:NSUTF8StringEncoding]];
    [postbody appendData:[[NSString stringWithFormat:@"\r\n--%@--", boundary] dataUsingEncoding:NSUTF8StringEncoding]];
    
    [urlRequest setHTTPBody:postbody];
    
    
    dispatch_async([self get_channel_send_queue], ^{
        NSError *error = nil;
		NSHTTPURLResponse *responseCode = nil;
        
        [DCTools checkData:[NSURLConnection sendSynchronousRequest:urlRequest returningResponse:&responseCode error:&error] withError:error];
        dispatch_sync(dispatch_get_main_queue(), ^{
            if ([UIApplication sharedApplication].networkActivityIndicatorVisible > 0)
                [UIApplication sharedApplication].networkActivityIndicatorVisible--;
            else if ([UIApplication sharedApplication].networkActivityIndicatorVisible < 0)
                [UIApplication sharedApplication].networkActivityIndicatorVisible = 0;
        });
	});
}

- (void)sendVideo:(NSURL*)videoURL mimeType:(NSString*)type {
    dispatch_async(dispatch_get_main_queue(), ^{
        [UIApplication sharedApplication].networkActivityIndicatorVisible++;
    });
    NSURL* channelURL = [NSURL URLWithString: [NSString stringWithFormat:@"https://discord.com/api/v9/channels/%@/messages", self.snowflake]];
    
    NSMutableURLRequest *urlRequest = [NSMutableURLRequest requestWithURL:channelURL cachePolicy:NSURLRequestReloadIgnoringLocalCacheData timeoutInterval:30];
    
    [urlRequest setHTTPMethod:@"POST"];
    
    NSString *boundary = @"---------------------------14737809831466499882746641449";
    NSString *contentType = [NSString stringWithFormat:@"multipart/form-data; boundary=%@", boundary];
    [urlRequest addValue:contentType forHTTPHeaderField: @"Content-Type"];
    [urlRequest addValue:DCServerCommunicator.sharedInstance.token forHTTPHeaderField:@"Authorization"];
    
    NSMutableData *postbody = NSMutableData.new;
    
    NSData *videoData = [NSData dataWithContentsOfURL:videoURL];
    NSString *filename = [type isEqualToString:@"mov"] ? @"upload.mov" : @"upload.mp4";
    NSString *videoContentType = [type isEqualToString:@"mov"] ? @"video/quicktime" : @"video/mp4";
    
    [postbody appendData:[[NSString stringWithFormat:@"\r\n--%@\r\n", boundary] dataUsingEncoding:NSUTF8StringEncoding]];
    [postbody appendData:[[NSString stringWithFormat:@"Content-Disposition: form-data; name=\"file\"; filename=\"%@\"\r\n", filename] dataUsingEncoding:NSUTF8StringEncoding]];
    [postbody appendData:[[NSString stringWithFormat:@"Content-Type: %@\r\n\r\n", videoContentType] dataUsingEncoding:NSUTF8StringEncoding]];
    [postbody appendData:videoData];
    [postbody appendData:[[NSString stringWithFormat:@"\r\n--%@\r\n", boundary] dataUsingEncoding:NSUTF8StringEncoding]];
    [postbody appendData:[@"Content-Disposition: form-data; name=\"content\"\r\n\r\n " dataUsingEncoding:NSUTF8StringEncoding]];
    [postbody appendData:[[NSString stringWithFormat:@"\r\n--%@--", boundary] dataUsingEncoding:NSUTF8StringEncoding]];
    
    [urlRequest setHTTPBody:postbody];
    
    dispatch_async([self get_channel_send_queue], ^{
        NSError *error = nil;
        NSHTTPURLResponse *responseCode = nil;
        
        NSData *responseData = [NSURLConnection sendSynchronousRequest:urlRequest returningResponse:&responseCode error:&error];
        
        if (error) {
            NSLog(@"Error sending video: %@", error.localizedDescription);
        } else {
            NSLog(@"Response: %@", [[NSString alloc] initWithData:responseData encoding:NSUTF8StringEncoding]);
        }
        
        dispatch_sync(dispatch_get_main_queue(), ^{
            if ([UIApplication sharedApplication].networkActivityIndicatorVisible > 0)
                [UIApplication sharedApplication].networkActivityIndicatorVisible--;
            else if ([UIApplication sharedApplication].networkActivityIndicatorVisible < 0)
                [UIApplication sharedApplication].networkActivityIndicatorVisible = 0;
        });
    });
}



- (void)sendTypingIndicator{
    dispatch_async([self get_channel_event_queue], ^{
    NSURL* channelURL = [NSURL URLWithString:[NSString stringWithFormat:@"https://discord.com/api/v9/channels/%@/typing", self.snowflake]];
    
    NSMutableURLRequest *urlRequest=[NSMutableURLRequest requestWithURL:channelURL cachePolicy:NSURLRequestReloadIgnoringLocalCacheData timeoutInterval:5]; // low timeout to avoid API spam
    [urlRequest setValue:@"no-store" forHTTPHeaderField:@"Cache-Control"];
    
    [urlRequest setHTTPMethod:@"POST"];
    
    [urlRequest addValue:DCServerCommunicator.sharedInstance.token forHTTPHeaderField:@"Authorization"];
    [urlRequest addValue:@"application/json" forHTTPHeaderField:@"Content-Type"];
        NSError *error = nil;
		NSHTTPURLResponse *responseCode = nil;
        
        //[UIApplication sharedApplication].networkActivityIndicatorVisible++;
        //[DCTools checkData:[NSURLConnection sendSynchronousRequest:urlRequest returningResponse:&responseCode error:&error] withError:error];
        [NSURLConnection sendSynchronousRequest:urlRequest returningResponse:&responseCode error:&error];
        /*if ([UIApplication sharedApplication].networkActivityIndicatorVisible > 0)
            [UIApplication sharedApplication].networkActivityIndicatorVisible--;
        else if ([UIApplication sharedApplication].networkActivityIndicatorVisible < 0)
            [UIApplication sharedApplication].networkActivityIndicatorVisible = 0;*/
    });
}

- (void)ackMessage:(NSString*)messageId{
	self.lastReadMessageId = messageId;
	dispatch_async([self get_channel_event_queue], ^{
		NSURL* channelURL = [NSURL URLWithString:[NSString stringWithFormat:@"https://discord.com/api/v9/channels/%@/messages/%@/ack", self.snowflake, messageId]];
		
		NSMutableURLRequest *urlRequest=[NSMutableURLRequest requestWithURL:channelURL cachePolicy:NSURLRequestReloadIgnoringLocalCacheData timeoutInterval:10];
        [urlRequest setValue:@"no-store" forHTTPHeaderField:@"Cache-Control"];
		
		[urlRequest setHTTPMethod:@"POST"];
		
		[urlRequest addValue:DCServerCommunicator.sharedInstance.token forHTTPHeaderField:@"Authorization"];
		[urlRequest addValue:@"application/json" forHTTPHeaderField:@"Content-Type"];
		NSError *error = nil;
		NSHTTPURLResponse *responseCode = nil;
        
        NSMutableData *postbody = NSMutableData.new;
        
        [postbody appendData:[@"{\"token\":null,\"last_viewed\":3287}" dataUsingEncoding:NSUTF8StringEncoding]];
        
        [urlRequest setHTTPBody:postbody];
        
        //[UIApplication sharedApplication].networkActivityIndicatorVisible++;
        //[DCTools checkData:[NSURLConnection sendSynchronousRequest:urlRequest returningResponse:&responseCode error:&error] withError:error];
        [NSURLConnection sendSynchronousRequest:urlRequest returningResponse:&responseCode error:&error];
        /*if ([UIApplication sharedApplication].networkActivityIndicatorVisible > 0)
            [UIApplication sharedApplication].networkActivityIndicatorVisible--;
        else if ([UIApplication sharedApplication].networkActivityIndicatorVisible < 0)
            [UIApplication sharedApplication].networkActivityIndicatorVisible = 0;*/
	});
}



- (NSArray*)getMessages:(int)numberOfMessages beforeMessage:(DCMessage*)message{
    NSString *token = DCServerCommunicator.sharedInstance.token;
    if (token.length == 0 || self.snowflake.length == 0) {
        [DCTools alert:@"Não foi possível carregar" withMessage:@"Conecte-se novamente antes de abrir o histórico."];
        return nil;
    }

    NSMutableArray *messages = NSMutableArray.new;
    NSMutableString *address = [[NSString stringWithFormat:@"https://discord.com/api/v9/channels/%@/messages?", self.snowflake] mutableCopy];
    if (numberOfMessages) [address appendString:[NSString stringWithFormat:@"limit=%i", numberOfMessages]];
    if (numberOfMessages && message) [address appendString:@"&"];
    if (message) [address appendString:[NSString stringWithFormat:@"before=%@", message.snowflake]];

    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:[NSURL URLWithString:address] cachePolicy:NSURLRequestReloadIgnoringLocalCacheData timeoutInterval:15];
    [request setValue:@"no-store" forHTTPHeaderField:@"Cache-Control"];
    [request addValue:token forHTTPHeaderField:@"Authorization"];
    [request addValue:@"application/json" forHTTPHeaderField:@"Content-Type"];

    NSError *requestError = nil;
    NSHTTPURLResponse *responseCode = nil;
    dispatch_sync(dispatch_get_main_queue(), ^{
        [UIApplication sharedApplication].networkActivityIndicatorVisible = YES;
    });
    NSData *response = [NSURLConnection sendSynchronousRequest:request returningResponse:&responseCode error:&requestError];
    dispatch_sync(dispatch_get_main_queue(), ^{
        [UIApplication sharedApplication].networkActivityIndicatorVisible = NO;
    });
    if (!response) {
        [DCTools alert:requestError.localizedDescription ?: @"Falha ao carregar mensagens" withMessage:requestError.localizedRecoverySuggestion ?: @"Confira sua conexão e tente novamente."];
        return nil;
    }
    if (![responseCode isKindOfClass:NSHTTPURLResponse.class] || responseCode.statusCode < 200 || responseCode.statusCode >= 300) {
        id errorJSON = [NSJSONSerialization JSONObjectWithData:response options:0 error:nil];
        NSString *serverMessage = [errorJSON isKindOfClass:NSDictionary.class] && [errorJSON[@"message"] isKindOfClass:NSString.class] ? errorJSON[@"message"] : nil;
        NSInteger statusCode = [responseCode isKindOfClass:NSHTTPURLResponse.class] ? responseCode.statusCode : 0;
        [DCTools alert:@"Falha ao carregar mensagens" withMessage:serverMessage ?: [NSString stringWithFormat:@"O servidor respondeu com HTTP %ld.", (long)statusCode]];
        return nil;
    }

    __block BOOL parsedAsArray = NO;
    __block NSString *parseErrorMessage = nil;
    dispatch_sync(dispatch_get_main_queue(), ^{
        NSError *parseError = nil;
        id parsed = [NSJSONSerialization JSONObjectWithData:response options:0 error:&parseError];
        if (![parsed isKindOfClass:NSArray.class]) {
            parseErrorMessage = parseError.localizedDescription;
            return;
        }
		parsedAsArray = YES;
		for (id jsonMessage in (NSArray *)parsed) {
			if ([jsonMessage isKindOfClass:NSDictionary.class]) {
				DCMessage *convertedMessage = [DCTools convertJsonMessage:jsonMessage];
				if (convertedMessage) [messages insertObject:convertedMessage atIndex:0];
			}
		}

        for (NSUInteger i = 0; i < messages.count; i++) {
            DCMessage *previousMessage = i == 0 ? message : messages[i - 1];
            DCMessage *currentMessage = messages[i];
            NSString *previousAuthorId = previousMessage.author.snowflake;
            NSString *currentAuthorId = currentMessage.author.snowflake;
            if (previousAuthorId.length == 0 || ![previousAuthorId isEqualToString:currentAuthorId] || !previousMessage.timestamp || !currentMessage.timestamp) continue;

            NSDateComponents *currentDate = [[NSCalendar currentCalendar] components:kCFCalendarUnitHour | kCFCalendarUnitDay | kCFCalendarUnitMonth | kCFCalendarUnitYear fromDate:currentMessage.timestamp];
            NSDateComponents *previousDate = [[NSCalendar currentCalendar] components:kCFCalendarUnitHour | kCFCalendarUnitDay | kCFCalendarUnitMonth | kCFCalendarUnitYear fromDate:previousMessage.timestamp];
            NSTimeInterval messageGap = [currentMessage.timestamp timeIntervalSinceDate:previousMessage.timestamp];
            if (messageGap < 0) messageGap = -messageGap;
            if (messageGap < 420 && currentDate.day == previousDate.day && currentDate.month == previousDate.month && currentDate.year == previousDate.year) {
                currentMessage.isGrouped = currentMessage.referencedMessage == nil;
                if (currentMessage.isGrouped) {
                    CGFloat contentWidth = UIScreen.mainScreen.bounds.size.width - 63;
                    CGSize authorNameSize = [currentMessage.author.globalName sizeWithFont:[UIFont boldSystemFontOfSize:15] constrainedToSize:CGSizeMake(contentWidth, MAXFLOAT) lineBreakMode:UILineBreakModeWordWrap];
                    currentMessage.contentHeight -= authorNameSize.height + 4;
                }
            }
        }
    });
    if (!parsedAsArray) {
        [DCTools alert:@"Resposta inválida" withMessage:parseErrorMessage ?: @"O histórico retornou um formato inesperado."];
        return nil;
    }
    return messages;
}

@end
